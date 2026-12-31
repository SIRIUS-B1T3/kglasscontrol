#include <QObject>
#include <QPainterPath>
#include <QPolygon>
#include <QQmlExtensionPlugin>
#include <QRegion>
#include <QWindow>
#include <QtQml>
#include <KWindowEffects>

class BlurHelper : public QObject
{
    Q_OBJECT
public:
    explicit BlurHelper(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void setRoundedBlur(QWindow *window, int x, int y, int w, int h, int radius, bool enabled)
    {
        if (!window) {
            return;
        }
        if (!enabled || w <= 0 || h <= 0) {
            KWindowEffects::enableBlurBehind(window, false);
            KWindowEffects::enableBackgroundContrast(window, false);
            return;
        }
        const int r = qBound(0, radius, qMin(w, h) / 2);
        QRegion region;
        if (r <= 1) {
            region = QRegion(x, y, w, h);
        } else {
            QPainterPath path;
            path.addRoundedRect(QRectF(x, y, w, h), r, r);
            region = QRegion(path.toFillPolygon().toPolygon());
        }
        KWindowEffects::enableBlurBehind(window, true, region);
        KWindowEffects::enableBackgroundContrast(window, true, 1.0, 1.12, 1.18, region);
    }
};

class KGlassBlurPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override
    {
        qmlRegisterType<BlurHelper>(uri, 1, 0, "BlurHelper");
    }
};

#include "kglassblur.moc"
