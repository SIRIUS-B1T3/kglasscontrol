#pragma once

#include <QEvent>
#include <QObject>
#include <QPointer>
#include <QQmlExtensionPlugin>
#include <QWindow>

class ControlBlurHelper : public QObject
{
    Q_OBJECT
public:
    explicit ControlBlurHelper(QObject *parent = nullptr);
    ~ControlBlurHelper() override;

    Q_INVOKABLE bool isBlurAvailable() const;
    Q_INVOKABLE void setBlur(QWindow *window, bool enable, int x, int y, int width, int height, int radius,
                             qreal contrast = 1.05, qreal intensity = 1.0, qreal saturation = 1.15);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void applyNow();
    void scheduleReapply();

    QPointer<QWindow> m_window;
    bool m_enabled = false;
    int m_x = 0;
    int m_y = 0;
    int m_width = 0;
    int m_height = 0;
    int m_radius = 0;
    qreal m_contrast = 1.05;
    qreal m_intensity = 1.0;
    qreal m_saturation = 1.15;
    bool m_reapplyScheduled = false;
};

class KGlassControlBlurPlugin : public QQmlExtensionPlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override;
};
