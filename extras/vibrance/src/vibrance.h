/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <kwin/effect/effect.h>

namespace KWin
{

class VibranceEffect : public Effect
{
    Q_OBJECT

public:
    VibranceEffect();
    void reconfigure(ReconfigureFlags flags) override;
    bool paintWindow(const RenderTarget &renderTarget, const RenderViewport &viewport,
                     EffectWindow *w, int mask, const Region &region, WindowPaintData &data) override;
    bool isActive() const override;

private:
    qreal m_saturation = 1.0;
};

} // namespace KWin
