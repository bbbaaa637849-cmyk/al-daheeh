import 'browser_document_stub.dart'
    if (dart.library.js_interop) 'browser_document_web.dart'
    as platform;

void setBrowserLocale(String localeCode) =>
    platform.setBrowserLocale(localeCode);
