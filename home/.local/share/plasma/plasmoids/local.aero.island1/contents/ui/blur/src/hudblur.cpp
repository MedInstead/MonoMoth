// Lets QML ask KWin to blur what is behind a notch-shaped or rounded area of a window.
#include <KWindowEffects>
#include <QFile>
#include <QPainterPath>
#include <QPointer>
#include <QQmlEngine>
#include <QQmlExtensionPlugin>
#include <QRegion>
#include <QWindow>
class HudBlur : public QObject {
    Q_OBJECT
    Q_PROPERTY(QWindow *window READ window WRITE setWindow NOTIFY changed)
    Q_PROPERTY(bool active MEMBER m_active NOTIFY changed)
    Q_PROPERTY(bool notch MEMBER m_notch NOTIFY changed)
    Q_PROPERTY(qreal x MEMBER m_x NOTIFY changed)
    Q_PROPERTY(qreal y MEMBER m_y NOTIFY changed)
    Q_PROPERTY(bool mask MEMBER m_mask NOTIFY changed) // let clicks outside the shape through
    Q_PROPERTY(qreal width MEMBER m_w NOTIFY changed)
    Q_PROPERTY(qreal height MEMBER m_h NOTIFY changed)
    Q_PROPERTY(qreal radius MEMBER m_r NOTIFY changed)
    Q_PROPERTY(qreal flare MEMBER m_f NOTIFY changed)
public:
    explicit HudBlur(QObject *p = nullptr) : QObject(p) { connect(this, &HudBlur::changed, this, &HudBlur::schedule); }
    ~HudBlur() override { if (m_win && m_on) KWindowEffects::enableBlurBehind(m_win, false); }
    Q_INVOKABLE bool resourceExists(const QString &path) const { return QFile::exists(path); }
    QWindow *window() const { return m_win; }
    void setWindow(QWindow *w) {
        if (w == m_win) return;
        if (m_win) { disconnect(m_win, nullptr, this, nullptr); if (m_on) KWindowEffects::enableBlurBehind(m_win, false); }
        m_win = w; m_on = false;
        if (w) connect(w, &QWindow::visibleChanged, this, &HudBlur::schedule);
        Q_EMIT changed();
    }
Q_SIGNALS:
    void changed();
private:
    void schedule() { if (!m_pending) { m_pending = true; QMetaObject::invokeMethod(this, &HudBlur::apply, Qt::QueuedConnection); } }
    void apply() {
        m_pending = false;
        if (!m_win) return;
        if (m_mask && m_w >= 1 && m_h >= 1) m_win->setMask(QRegion(QRectF(m_x, m_y, m_w, m_h).toAlignedRect()));
        if (!m_active || !m_win->isVisible() || m_w < 1 || m_h < 1) { if (m_on) KWindowEffects::enableBlurBehind(m_win, false); m_on = false; return; }
        QPainterPath p;
        const qreal l = m_x, e = m_x + m_w, r = qMin(m_r, m_h / 2), f = m_f;
        if (m_notch) {
            p.moveTo(l - f, 0); p.arcTo(l - 2 * f, 0, 2 * f, 2 * f, 90, -90);
            p.lineTo(l, m_h - r); p.arcTo(l, m_h - 2 * r, 2 * r, 2 * r, 180, 90);
            p.lineTo(e - r, m_h); p.arcTo(e - 2 * r, m_h - 2 * r, 2 * r, 2 * r, 270, 90);
            p.lineTo(e, f); p.arcTo(e, 0, 2 * f, 2 * f, 180, -90);
            p.closeSubpath();
        } else p.addRoundedRect(QRectF(l, m_y, m_w, m_h), r, r);
        const QRegion region(p.toFillPolygon().toPolygon());
        if (region.isEmpty()) return;
        KWindowEffects::enableBlurBehind(m_win, true, region);
        m_on = true;
    }
    QPointer<QWindow> m_win;
    bool m_active = false, m_notch = true, m_on = false, m_pending = false;
    bool m_mask = false;
    qreal m_y = 0, m_x = 0, m_w = 0, m_h = 0, m_r = 0, m_f = 0;
};
class HudBlurPlugin : public QQmlExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override { qmlRegisterType<HudBlur>(uri, 1, 0, "HudBlur"); }
};
#include "hudblur.moc"
