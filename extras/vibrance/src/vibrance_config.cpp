/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "vibrance_config.h"

#include <KConfigGroup>
#include <KPluginFactory>
#include <KSharedConfig>

#include <QDBusConnection>
#include <QDBusMessage>
#include <QHBoxLayout>
#include <QLabel>
#include <QSlider>
#include <QSpinBox>
#include <QVBoxLayout>

K_PLUGIN_CLASS(VibranceEffectConfig)

VibranceEffectConfig::VibranceEffectConfig(QObject *parent, const KPluginMetaData &data)
    : KCModule(parent, data)
{
    auto *layout = new QVBoxLayout(widget());

    auto *label = new QLabel(QStringLiteral("Saturation (%):"), widget());
    layout->addWidget(label);

    auto *row = new QHBoxLayout();
    m_slider = new QSlider(Qt::Horizontal, widget());
    m_slider->setRange(0, 200);
    row->addWidget(m_slider);

    m_spinBox = new QSpinBox(widget());
    m_spinBox->setRange(0, 200);
    m_spinBox->setSuffix(QStringLiteral("%"));
    row->addWidget(m_spinBox);

    layout->addLayout(row);
    layout->addStretch();

    connect(m_slider, &QSlider::valueChanged, m_spinBox, &QSpinBox::setValue);
    connect(m_spinBox, QOverload<int>::of(&QSpinBox::valueChanged), m_slider, &QSlider::setValue);
    connect(m_spinBox, QOverload<int>::of(&QSpinBox::valueChanged), this, [this]() {
        setNeedsSave(true);
    });

    load();
}

void VibranceEffectConfig::load()
{
    KCModule::load();
    KSharedConfigPtr config = KSharedConfig::openConfig(QStringLiteral("kwinrc"));
    KConfigGroup group = config->group(QStringLiteral("Effect-vibrance"));
    qreal saturation = group.readEntry(QStringLiteral("Saturation"), 1.0);
    m_spinBox->setValue(qRound(saturation * 100));
    setNeedsSave(false);
}

void VibranceEffectConfig::save()
{
    KCModule::save();
    KSharedConfigPtr config = KSharedConfig::openConfig(QStringLiteral("kwinrc"));
    KConfigGroup group = config->group(QStringLiteral("Effect-vibrance"));
    group.writeEntry(QStringLiteral("Saturation"), m_spinBox->value() / 100.0);
    config->sync();

    QDBusMessage msg = QDBusMessage::createMethodCall(
        QStringLiteral("org.kde.KWin"),
        QStringLiteral("/Effects"),
        QStringLiteral("org.kde.kwin.Effects"),
        QStringLiteral("reconfigureEffect"));
    msg << QStringLiteral("vibrance");
    QDBusConnection::sessionBus().send(msg);
}

void VibranceEffectConfig::defaults()
{
    m_spinBox->setValue(100);
    setNeedsSave(true);
}

#include "vibrance_config.moc"
