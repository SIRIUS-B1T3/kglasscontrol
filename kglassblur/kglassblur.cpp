#include "kglassblur.h"

#include <KWindowEffects>
#include <QRegion>
#include <QtQml/qqml.h>
#include <algorithm>
#include <cmath>

static QRegion roundedRectRegion(int x, int y, int w, int h, int r)
{
    if (w <= 0 || h <= 0) {
        return QRegion();
    }
    const int radius = qBound(0, r, qMin(w, h) / 2);
    if (radius <= 0) {
        return QRegion(x, y, w, h);
    }

    QRegion region;
    const int midH = h - 2 * radius;
    if (midH > 0) {
        region += QRect(x, y + radius, w, midH);
    }

    const double rf = static_cast<double>(radius);
    for (int i = 0; i < radius; ++i) {
        const double dy = rf - (i + 0.5);
        const double dx = rf - std::sqrt(std::max(0.0, rf * rf - dy * dy));
        const int inset = static_cast<int>(std::ceil(dx));
        const int spanW = w - 2 * inset;
        if (spanW > 0) {
            region += QRect(x + inset, y + i, spanW, 1);
            region += QRect(x + inset, y + h - 1 - i, spanW, 1);
        }
    }
    return region;
}

BlurHelper::BlurHelper(QObject *parent)
    : QObject(parent)
{
}

bool BlurHelper::isBlurAvailable() const
{
    return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
}

void BlurHelper::setBlur(QWindow *window, bool enable, int x, int y, int width, int height, int radius,
                         qreal contrast, qreal intensity, qreal saturation)
{
    if (!window) {
        return;
    }
    if (!enable || width <= 0 || height <= 0) {
        KWindowEffects::enableBlurBehind(window, false);
        KWindowEffects::enableBackgroundContrast(window, false);
        return;
    }

    const QRegion region = roundedRectRegion(x, y, width, height, radius);
    KWindowEffects::enableBlurBehind(window, true, region);
    KWindowEffects::enableBackgroundContrast(
        window,
        true,
        qBound(0.2, contrast, 3.0),
        qBound(0.2, intensity, 2.5),
        qBound(0.0, saturation, 3.0),
        region
    );
}

void KGlassBlurPlugin::registerTypes(const char *uri)
{
    qmlRegisterType<BlurHelper>(uri, 1, 0, "BlurHelper");
}
