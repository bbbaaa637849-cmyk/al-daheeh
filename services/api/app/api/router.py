from fastapi import APIRouter

from app.modules.admin.router import router as dashboard_admin_router
from app.modules.ai.admin_router import router as ai_admin_router
from app.modules.ai.router import router as ai_router
from app.modules.assessments.admin_router import router as assessments_admin_router
from app.modules.assessments.quiz_admin_router import router as quizzes_admin_router
from app.modules.assessments.quiz_router import attempt_router as quiz_attempts_router
from app.modules.assessments.quiz_router import router as quizzes_router
from app.modules.assessments.router import router as assessments_router
from app.modules.assessments.router import saved_router as saved_questions_router
from app.modules.auth.admin_router import router as admin_auth_router
from app.modules.auth.router import router as auth_router
from app.modules.auth.session_router import admin_router as admin_sessions_router
from app.modules.auth.session_router import router as sessions_router
from app.modules.calculator.router import router as calculator_router
from app.modules.catalog.admin_router import router as catalog_admin_router
from app.modules.catalog.router import router as catalog_router
from app.modules.files.router import router as files_router
from app.modules.library.router import router as library_router
from app.modules.library.router import workspace_router
from app.modules.notifications.router import admin_router as notifications_admin_router
from app.modules.notifications.router import group_router as notification_groups_admin_router
from app.modules.notifications.router import router as notifications_router
from app.modules.planner.router import router as planner_router
from app.modules.progress.router import router as progress_router
from app.modules.system.router import router as system_router
from app.modules.users.admin_router import router as users_admin_router
from app.modules.users.router import router as users_router

api_router = APIRouter()
api_router.include_router(ai_router)
api_router.include_router(ai_admin_router)
api_router.include_router(dashboard_admin_router)
api_router.include_router(notifications_router)
api_router.include_router(notifications_admin_router)
api_router.include_router(notification_groups_admin_router)
api_router.include_router(assessments_router)
api_router.include_router(saved_questions_router)
api_router.include_router(assessments_admin_router)
api_router.include_router(quizzes_router)
api_router.include_router(quiz_attempts_router)
api_router.include_router(quizzes_admin_router)
api_router.include_router(system_router)
api_router.include_router(auth_router)
api_router.include_router(sessions_router)
api_router.include_router(admin_sessions_router)
api_router.include_router(admin_auth_router)
api_router.include_router(users_router)
api_router.include_router(users_admin_router)
api_router.include_router(catalog_router)
api_router.include_router(catalog_admin_router)
api_router.include_router(files_router)
api_router.include_router(library_router)
api_router.include_router(workspace_router)
api_router.include_router(planner_router)
api_router.include_router(progress_router)
api_router.include_router(calculator_router)
