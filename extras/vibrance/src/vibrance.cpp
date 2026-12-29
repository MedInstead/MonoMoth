/*
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "vibrance.h"

#include <kwin/effect/effecthandler.h>
#include <KSharedConfig>
#include <KConfigGroup>

namespace KWin
{

VibranceEffect::VibranceEffect()
{
    reconfigure(ReconfigureAll);
}

void VibranceEffect::reconfigure(ReconfigureFlags)
{
    KSharedConfigPtr config = KSharedConfig::openConfig(QStringLiteral("kwinrc"));
    KConfigGroup group = config->group(QStringLiteral("Effect-vibrance"));
    m_saturation = group.readEntry(QStringLiteral("Saturation"), 1.0);
}

bool VibranceEffect::isActive() const
{
    return m_saturation != 1.0;
}

bool VibranceEffect::paintWindow(const RenderTarget &renderTarget, const RenderViewport &viewport,
                                  EffectWindow *w, int mask, const Region &region, WindowPaintData &data)
{
    if (isActive()) {
        data.multiplySaturation(m_saturation);
    }
    return effects->paintWindow(renderTarget, viewport, w, mask, region, data);
}

} // namespace KWin

KWIN_EFFECT_FACTORY(KWin::VibranceEffect, "metadata.json")

#include "vibrance.moc"
