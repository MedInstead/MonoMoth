/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <KCModule>

class QSpinBox;
class QSlider;

class VibranceEffectConfig : public KCModule
{
    Q_OBJECT

public:
    explicit VibranceEffectConfig(QObject *parent, const KPluginMetaData &data);

    void load() override;
    void save() override;
    void defaults() override;

private:
    QSpinBox *m_spinBox;
    QSlider *m_slider;
};
