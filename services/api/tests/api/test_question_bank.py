from __future__ import annotations

import json
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI
from sqlalchemy import func, select

from app.modules.assessments.models import Question, QuestionRevision
from app.modules.users.models import ADMIN_ROLE_ID, UserRole

REGISTRATION = {
    "email": "questions@example.com",
    "display_name": "Question Student",
    "password": "correct horse battery staple",
    "password_confirmation": "correct horse battery staple",
    "preferred_ui_locale": "en",
    "preferred_content_locale": "ar",
}


def bearer(access_token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {access_token}"}


async def _register(
    client: httpx.AsyncClient, *, email: str = "questions@example.com"
) -> dict[str, object]:
    response = await client.post("/api/v1/auth/register", json={**REGISTRATION, "email": email})
    assert response.status_code == 201, response.text
    return response.json()


async def _admin(client: httpx.AsyncClient, app: FastAPI) -> tuple[dict[str, str], UUID]:
    authenticated = await _register(client)
    user_id = UUID(authenticated["user"]["id"])
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=user_id, role_id=ADMIN_ROLE_ID))
        await session.commit()
    return bearer(authenticated["tokens"]["access_token"]), user_id


async def _catalog(
    client: httpx.AsyncClient, headers: dict[str, str]
) -> tuple[dict[str, object], dict[str, object], dict[str, object]]:
    subject_response = await client.post(
        "/api/v1/admin/subjects",
        headers=headers,
        json={
            "status": "published",
            "translations": [
                {"locale": "en", "name": "Mathematics"},
                {"locale": "ar", "name": "الرياضيات"},
            ],
        },
    )
    assert subject_response.status_code == 201, subject_response.text
    subject = subject_response.json()
    chapter_response = await client.post(
        "/api/v1/admin/chapters",
        headers=headers,
        json={
            "subject_id": subject["id"],
            "status": "published",
            "translations": [
                {"locale": "en", "name": "Algebra"},
                {"locale": "ar", "name": "الجبر"},
            ],
        },
    )
    assert chapter_response.status_code == 201, chapter_response.text
    chapter = chapter_response.json()
    lesson_response = await client.post(
        "/api/v1/admin/content",
        headers=headers,
        json={
            "kind": "lesson",
            "subject_id": subject["id"],
            "chapter_id": chapter["id"],
            "status": "published",
            "translations": [
                {
                    "locale": "en",
                    "title": "Linear equations",
                    "description": "Solve equations",
                    "body": "A linear equation has one variable.",
                },
                {
                    "locale": "ar",
                    "title": "المعادلات الخطية",
                    "description": "حل المعادلات",
                    "body": "المعادلة الخطية لها متغير واحد.",
                },
            ],
        },
    )
    assert lesson_response.status_code == 201, lesson_response.text
    return subject, chapter, lesson_response.json()


def _question_payload(
    subject_id: str,
    *,
    chapter_id: str | None = None,
    lesson_id: str | None = None,
    question_type: str = "multiple_choice",
    difficulty: str = "medium",
    correct_answer: object = "b",
    marks: int = 2,
    status: str = "published",
) -> dict[str, object]:
    options: list[dict[str, object]] = []
    if question_type == "multiple_choice":
        options = [
            {
                "key": "a",
                "translations": [
                    {"locale": "en", "text": "Three"},
                    {"locale": "ar", "text": "ثلاثة"},
                ],
            },
            {
                "key": "b",
                "translations": [
                    {"locale": "en", "text": "Four"},
                    {"locale": "ar", "text": "أربعة"},
                ],
            },
        ]
    return {
        "subject_id": subject_id,
        "chapter_id": chapter_id,
        "lesson_id": lesson_id,
        "difficulty": difficulty,
        "question_type": question_type,
        "translations": [
            {
                "locale": "en",
                "question_text": "What is two plus two?",
                "explanation": "Adding two and two gives four.",
            },
            {
                "locale": "ar",
                "question_text": "ما ناتج اثنين زائد اثنين؟",
                "explanation": "جمع اثنين واثنين يساوي أربعة.",
            },
        ],
        "options": options,
        "correct_answer": correct_answer,
        "marks": marks,
        "status": status,
    }


async def _create_question(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    payload: dict[str, object],
) -> dict[str, object]:
    response = await client.post("/api/v1/admin/questions", headers=headers, json=payload)
    assert response.status_code == 201, response.text
    return response.json()


async def test_question_routes_require_authentication_and_admin_role(
    client: httpx.AsyncClient,
) -> None:
    unauthenticated = await client.get("/api/v1/questions")
    student = await _register(client)
    student_headers = bearer(student["tokens"]["access_token"])
    forbidden = await client.post(
        "/api/v1/admin/questions",
        headers=student_headers,
        json=_question_payload(str(uuid4())),
    )

    assert unauthenticated.status_code == 401
    assert unauthenticated.json()["code"] == "unauthorized"
    assert forbidden.status_code == 403
    assert forbidden.json()["code"] == "forbidden"


async def test_student_browse_filters_pagination_and_never_leaks_answers(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, chapter, lesson = await _catalog(client, admin_headers)
    first = await _create_question(
        client,
        admin_headers,
        _question_payload(
            str(subject["id"]),
            chapter_id=str(chapter["id"]),
            lesson_id=str(lesson["id"]),
            difficulty="easy",
        ),
    )
    second = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), difficulty="hard", marks=5),
    )
    draft = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), status="draft"),
    )

    page = await client.get(
        "/api/v1/questions", headers=admin_headers, params={"locale": "ar", "limit": 1}
    )
    assert page.status_code == 200, page.text
    page_body = page.json()
    assert len(page_body["items"]) == 1
    assert page_body["next_cursor"] is not None
    serialized = json.dumps(page_body)
    assert "correct_answer" not in serialized
    assert "explanation" not in serialized

    next_page = await client.get(
        "/api/v1/questions",
        headers=admin_headers,
        params={"locale": "ar", "limit": 1, "cursor": page_body["next_cursor"]},
    )
    visible_ids = {page_body["items"][0]["id"], next_page.json()["items"][0]["id"]}
    assert visible_ids == {first["id"], second["id"]}
    assert draft["id"] not in visible_ids

    filtered = await client.get(
        "/api/v1/questions",
        headers=admin_headers,
        params={
            "subject_id": subject["id"],
            "chapter_id": chapter["id"],
            "difficulty": "easy",
        },
    )
    assert [item["id"] for item in filtered.json()["items"]] == [first["id"]]
    detail = await client.get(
        f"/api/v1/questions/{first['id']}",
        headers=admin_headers,
        params={"locale": "ar"},
    )
    assert detail.status_code == 200
    assert detail.json()["question_text"] == "ما ناتج اثنين زائد اثنين؟"
    assert "correct_answer" not in detail.json()
    assert "explanation" not in detail.json()


async def test_server_grades_all_question_types_and_reveals_explanation_after_submit(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    cases: list[tuple[str, object, object, object]] = [
        ("multiple_choice", "b", "a", "b"),
        ("true_false", True, False, True),
        ("numerical", 4, 5, 4.0),
        ("short_answer", "Cairo", "Alexandria", "  cairo  "),
    ]
    for question_type, correct_answer, wrong_answer, submitted_correct in cases:
        created = await _create_question(
            client,
            admin_headers,
            _question_payload(
                str(subject["id"]),
                question_type=question_type,
                correct_answer=correct_answer,
                marks=3,
            ),
        )
        question_id = created["id"]
        revision_id = created["current_revision_id"]
        wrong = await client.post(
            f"/api/v1/questions/{question_id}/submissions",
            headers=admin_headers,
            json={"revision_id": revision_id, "answer": wrong_answer},
        )
        assert wrong.status_code == 201, wrong.text
        assert wrong.json()["is_correct"] is False
        assert wrong.json()["awarded_marks"] == 0
        assert wrong.json()["correct_answer"] == correct_answer
        assert wrong.json()["explanation"] == "Adding two and two gives four."

        correct = await client.post(
            f"/api/v1/questions/{question_id}/submissions",
            headers=admin_headers,
            json={"revision_id": revision_id, "answer": submitted_correct},
        )
        assert correct.status_code == 201, correct.text
        assert correct.json()["is_correct"] is True
        assert correct.json()["awarded_marks"] == 3

    true_false = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), question_type="true_false", correct_answer=True),
    )
    invalid = await client.post(
        f"/api/v1/questions/{true_false['id']}/submissions",
        headers=admin_headers,
        json={"revision_id": true_false["current_revision_id"], "answer": "true"},
    )
    assert invalid.status_code == 422
    assert invalid.json()["code"] == "invalid_question_answer"


async def test_short_answer_partial_credit_and_numerical_unit_do_not_leak_answers(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    short_payload = _question_payload(
        str(subject["id"]),
        question_type="short_answer",
        correct_answer="Voltage equals current times resistance",
        marks=4,
    )
    short_payload["partial_credit_keywords"] = ["voltage", "resistance"]
    short = await _create_question(client, admin_headers, short_payload)
    detail = await client.get(f"/api/v1/questions/{short['id']}", headers=admin_headers)
    assert detail.status_code == 200
    assert "correct_answer" not in detail.json()
    assert "partial_credit_keywords" not in detail.json()
    assert "explanation" not in detail.json()
    result = await client.post(
        f"/api/v1/questions/{short['id']}/submissions",
        headers=admin_headers,
        json={"revision_id": short["current_revision_id"], "answer": "Voltage increases"},
    )
    assert result.status_code == 201, result.text
    assert result.json()["is_correct"] is False
    assert result.json()["awarded_marks"] == 2

    numeric_payload = _question_payload(
        str(subject["id"]), question_type="numerical", correct_answer=10
    )
    numeric_payload["unit"] = "V"
    numeric = await _create_question(client, admin_headers, numeric_payload)
    numeric_view = await client.get(f"/api/v1/questions/{numeric['id']}", headers=admin_headers)
    assert numeric_view.json()["unit"] == "V"
    assert "correct_answer" not in numeric_view.json()

    bad_payload = dict(numeric_payload, partial_credit_keywords=["voltage"])
    bad = await client.post("/api/v1/admin/questions", headers=admin_headers, json=bad_payload)
    assert bad.status_code == 422


async def test_admin_edit_creates_immutable_revision_and_delete_preserves_attempts(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    original_payload = _question_payload(str(subject["id"]), correct_answer="b")
    created = await _create_question(client, admin_headers, original_payload)
    old_revision_id = created["current_revision_id"]
    updated_payload = {
        **original_payload,
        "difficulty": "hard",
        "correct_answer": "a",
        "translations": [
            {
                "locale": "en",
                "question_text": "Choose three.",
                "explanation": "Three is option A.",
            }
        ],
    }
    updated = await client.put(
        f"/api/v1/admin/questions/{created['id']}",
        headers=admin_headers,
        json=updated_payload,
    )
    assert updated.status_code == 200, updated.text
    assert updated.json()["version"] == 2
    assert updated.json()["current_revision_id"] != old_revision_id

    disposable = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), status="draft"),
    )
    hard_deleted = await client.delete(
        f"/api/v1/admin/questions/{disposable['id']}", headers=admin_headers
    )
    deleted_detail = await client.get(
        f"/api/v1/admin/questions/{disposable['id']}", headers=admin_headers
    )
    assert hard_deleted.status_code == 204
    assert deleted_detail.status_code == 404

    old_attempt = await client.post(
        f"/api/v1/questions/{created['id']}/submissions",
        headers=admin_headers,
        json={"revision_id": old_revision_id, "answer": "b"},
    )
    assert old_attempt.status_code == 201, old_attempt.text
    assert old_attempt.json()["is_correct"] is True

    deleted = await client.delete(f"/api/v1/admin/questions/{created['id']}", headers=admin_headers)
    hidden = await client.get(f"/api/v1/questions/{created['id']}", headers=admin_headers)
    admin_detail = await client.get(
        f"/api/v1/admin/questions/{created['id']}", headers=admin_headers
    )
    assert deleted.status_code == 204
    assert hidden.status_code == 404
    assert admin_detail.json()["status"] == "archived"
    blocked_attempt = await client.post(
        f"/api/v1/questions/{created['id']}/submissions",
        headers=admin_headers,
        json={"revision_id": old_revision_id, "answer": "b"},
    )
    assert blocked_attempt.status_code == 404

    async with test_app.state.database.session_factory() as session:
        revision_count = await session.scalar(
            select(func.count(QuestionRevision.id)).where(
                QuestionRevision.question_id == UUID(created["id"])
            )
        )
    assert revision_count == 2


async def test_admin_imports_json_and_csv_atomically(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    flat_question = {
        "subject_id": subject["id"],
        "difficulty": "easy",
        "question_type": "true_false",
        "question_text": "Two is even.",
        "correct_answer": True,
        "explanation": "Two is divisible by two.",
        "marks": 1,
        "status": "published",
    }
    json_import = await client.post(
        "/api/v1/admin/questions/import",
        headers=admin_headers,
        json={"format": "json", "locale": "en", "content": json.dumps([flat_question])},
    )
    assert json_import.status_code == 201, json_import.text
    assert json_import.json()["created_count"] == 1

    csv_content = "\n".join(
        [
            "subject_id,difficulty,question_type,question_text,correct_answer,explanation,marks,status",
            (
                f"{subject['id']},medium,numerical,What is 3 plus 3?,6,"
                "Three plus three is six.,2,published"
            ),
        ]
    )
    csv_import = await client.post(
        "/api/v1/admin/questions/import",
        headers=admin_headers,
        json={"format": "csv", "locale": "en", "content": csv_content},
    )
    assert csv_import.status_code == 201, csv_import.text
    assert csv_import.json()["created_count"] == 1

    invalid_batch = [flat_question, {**flat_question, "subject_id": str(uuid4())}]
    invalid = await client.post(
        "/api/v1/admin/questions/import",
        headers=admin_headers,
        json={"format": "json", "locale": "en", "content": json.dumps(invalid_batch)},
    )
    assert invalid.status_code == 404
    after = await client.get("/api/v1/admin/questions", headers=admin_headers)
    assert len(after.json()["items"]) == 2


async def test_question_classification_must_match_catalog_hierarchy(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, lesson = await _catalog(client, admin_headers)
    second_subject_response = await client.post(
        "/api/v1/admin/subjects",
        headers=admin_headers,
        json={
            "status": "published",
            "translations": [{"locale": "en", "name": "Physics"}],
        },
    )
    mismatched = await client.post(
        "/api/v1/admin/questions",
        headers=admin_headers,
        json=_question_payload(
            str(second_subject_response.json()["id"]), lesson_id=str(lesson["id"])
        ),
    )
    assert mismatched.status_code == 422
    assert mismatched.json()["code"] == "invalid_catalog_relationship"

    async with test_app.state.database.session_factory() as session:
        question_count = await session.scalar(select(func.count(Question.id)))
    assert question_count == 0
