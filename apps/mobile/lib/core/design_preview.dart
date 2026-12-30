/// Design preview builds only (`flutter build web --dart-define=XP_PREVIEW_ROUTE=/home`):
/// start in the demo catalog on that page with the built-in theme, so
/// screens can be screenshotted without a panel or device. Empty in every
/// normal build (compile-time constant), so nothing changes there.
const kPreviewRoute = String.fromEnvironment('XP_PREVIEW_ROUTE');

bool get isDesignPreview => kPreviewRoute.isNotEmpty;
