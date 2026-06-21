# Hotbar Icon Guard (B42)

A tiny client-side safety patch that stops a single broken hotbar icon from
**flooding your console and tanking your FPS** in Project Zomboid B42.

## The problem

Vanilla `ISHotbar:render` (`media/lua/client/Hotbar/ISHotbar.lua`) draws each
attached item's icon like this:

```lua
local tex = item:getTexture()
self:drawTexture(tex, slotX + (tex:getWidth() / 2), ...)
```

There's no null check. If an item attached to your hotbar has an icon texture
that **failed to load** (a malformed or missing icon shipped by some mod),
`getTexture()` returns `nil` and `tex:getWidth()` throws a Lua error — **every
single render frame**. The hotbar renders constantly, so the console fills with
errors and your framerate craters for as long as that item is on the hotbar.

## The fix

This mod re-applies a guarded copy of `ISHotbar:render` that wraps the icon draw
in a `if tex then ... end` null check:

- A **missing icon is simply skipped** instead of crashing — the rest of the
  hotbar renders normally.
- The offending item's **full type is printed once** to the console
  (`[HotbarIconGuard] Hotbar item has no texture ...`) so you can identify which
  item/mod shipped the broken icon.

The override is applied on `OnGameBoot`, **not** at file-load time. PZ's bulk
loader re-executes vanilla `ISHotbar.lua` after individual mod files load, which
would clobber a load-time override; `OnGameBoot` runs after all Lua is loaded, so
this patch wins.

## Notes

- Pure client-side UI patch. **No gameplay change.**
- Standalone, no dependencies, load order irrelevant.
- Safe to add or remove at any time.
