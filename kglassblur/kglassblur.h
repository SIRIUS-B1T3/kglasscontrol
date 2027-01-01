#pragma once

#include <QObject>
#include <QQmlExtensionPlugin>
#include <QWindow>

class BlurHelper : public QObject
{
    Q_OBJECT
public:
    explicit BlurHelper(QObject *parent = nullptr);

    Q_INVOKABLE bool isBlurAvailable() const;
    Q_INVOKABLE void setBlur(QWindow *window, bool enable, int x, int y, int width, int height, int radius,
                             qreal contrast = 1.05, qreal intensity = 1.0, qreal saturation = 1.15);
};

class KGlassBlurPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override;
};
