#include "kglassblur.h"

#include <KWindowEffects>
#include <QRegion>
#include <QTimer>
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

ControlBlurHelper::ControlBlurHelper(QObject *parent)
    : QObject(parent)
{
}

ControlBlurHelper::~ControlBlurHelper()
{
    if (m_window) {
        m_window->removeEventFilter(this);
    }
}

bool ControlBlurHelper::isBlurAvailable() const
{
    return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
}

void ControlBlurHelper::setBlur(QWindow *window, bool enable, int x, int y, int width, int height, int radius,
                                qreal contrast, qreal intensity, qreal saturation)
{
    if (m_window && m_window != window) {
        m_window->removeEventFilter(this);
    }
    if (window && m_window != window) {
        m_window = window;
        m_window->installEventFilter(this);
    }

    m_enabled = enable && width > 0 && height > 0;
    m_x = x;
    m_y = y;
    m_width = width;
    m_height = height;
    m_radius = radius;
    m_contrast = contrast;
    m_intensity = intensity;
    m_saturation = saturation;

    applyNow();
    if (m_enabled) {
        scheduleReapply();
    }
}

void ControlBlurHelper::applyNow()
{
    if (!m_window) {
        return;
    }
    if (!m_enabled) {
        KWindowEffects::enableBlurBehind(m_window, false);
        KWindowEffects::enableBackgroundContrast(m_window, false);
        return;
    }
    // Pencere kapanıyorken (!isVisible()) blur'ü KESİNLİKLE kaldırma —
    // KWin kapanış animasyonu boyunca mevcut yuvarlak blur maskesini arayüzle birlikte yumuşakça eritir.
    if (m_width <= 0 || m_height <= 0 || !m_window->isVisible()) {
        return;
    }

    const QRegion region = roundedRectRegion(m_x, m_y, m_width, m_height, m_radius);
    KWindowEffects::enableBlurBehind(m_window, true, region);
    KWindowEffects::enableBackgroundContrast(
        m_window,
        true,
        qBound(0.2, m_contrast, 3.0),
        qBound(0.2, m_intensity, 2.5),
        qBound(0.0, m_saturation, 3.0),
        region
    );
}

void ControlBlurHelper::scheduleReapply()
{
    if (m_reapplyScheduled || !m_window || !m_enabled) {
        return;
    }
    m_reapplyScheduled = true;
    QTimer::singleShot(0, this, [this]() {
        m_reapplyScheduled = false;
        if (m_window && m_enabled && m_window->isVisible()) {
            applyNow();
        }
    });
}

bool ControlBlurHelper::eventFilter(QObject *watched, QEvent *event)
{
    if (watched == m_window) {
        switch (event->type()) {
        case QEvent::Hide:
            // Kapanış animasyonu sırasında blur'ü kaldırma; KWin animasyonu tamamlanana kadar maskeyi korur.
            break;
        case QEvent::Show:
        case QEvent::Expose:
        case QEvent::Resize:
        case QEvent::PlatformSurface:
        case QEvent::ThemeChange:
        case QEvent::PaletteChange:
            if (m_enabled) {
                scheduleReapply();
            }
            break;
        default:
            break;
        }
    }
    return QObject::eventFilter(watched, event);
}

void KGlassControlBlurPlugin::registerTypes(const char *uri)
{
    qmlRegisterType<ControlBlurHelper>(uri, 1, 0, "ControlBlurHelper");
}
