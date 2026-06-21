--[[ ============================================================================
     Hotbar Icon Guard
     ----------------------------------------------------------------------------
     Vanilla ISHotbar:render (media/lua/client/Hotbar/ISHotbar.lua) does:

         local tex = item:getTexture()
         self:drawTexture(tex, slotX + (tex:getWidth() / 2), ...)   -- line 52

     If an attached hotbar item's icon texture failed to load, getTexture()
     returns nil and tex:getWidth() throws -- EVERY render frame, flooding the
     console and tanking FPS.

     This re-applies a guarded copy of render. IMPORTANT: the override is applied
     on OnGameBoot, NOT at file-load time. Applying it at load time gets clobbered
     because PZ's bulk loader re-executes vanilla ISHotbar.lua afterwards, resetting
     :render back to vanilla. OnGameBoot runs after all lua is loaded, so ours wins.

     The texture draw is wrapped in `if tex then ... end`: a missing icon is
     skipped instead of crashing, and the offending item's full type is printed
     ONCE so the broken item/mod can be identified.

     Client-only UI patch. No gameplay change. Remove anytime.
     ========================================================================= ]]

print("[HotbarIconGuard] file loaded; will apply render override on OnGameBoot")

local function applyHotbarGuard()
	if not ISHotbar or not ISHotbar.render then
		print("[HotbarIconGuard] ERROR: ISHotbar not available; override NOT applied")
		return
	end

	local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)
	local reported = {}  -- log each missing-icon item type only once

	function ISHotbar:render()
		if (self.playerNum > 0) or JoypadState.players[self.playerNum+1] then
			self:setVisible(false);
			-- Don't remove this from the screen, we need update() to call refresh().
		end

		self:drawRectBorderStatic(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b);

		local mouseOverSlotIndex = self:getSlotIndexAt(self:getMouseX(), self:getMouseY())

		local draggedItem = nil
		if ISMouseDrag.dragging and (mouseOverSlotIndex ~= -1) then
			local dragging = ISInventoryPane.getActualItems(ISMouseDrag.dragging)
			local slot = self.availableSlot[mouseOverSlotIndex]
			for _,item in ipairs(dragging) do
				if self:canBeAttached(slot, item) then
					draggedItem = item
					break
				end
			end
		end

		local slotX = self.margins+1;

		for i, slot in pairs(self.availableSlot) do
			self:drawRectBorderStatic(slotX, self.margins+1, self.slotWidth, self.slotHeight, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b);
			self:drawText(tostring(i), slotX + 3, self.margins + 2, self.textColor.r, self.textColor.g, self.textColor.b, self.textColor.a, self.font);
			local item = self.attachedItems[i]
			if i == mouseOverSlotIndex then
				local r,g,b = 1,1,1
				if draggedItem then
					item = draggedItem
				elseif ISMouseDrag.dragging then
					r,g,b = 1,0,0
				end
				self:drawRect(slotX, self.margins+1, self.slotWidth, self.slotHeight, 0.2, r, g, b, 1);
				local slotName = getTextOrNull("IGUI_HotbarAttachment_" .. slot.slotType) or slot.name;
				local textWid = getTextManager():MeasureStringX(UIFont.Small, slotName)
				self:drawRect(slotX + (self.slotWidth - textWid) / 2 - 2, 0 - FONT_HGT_SMALL, textWid + 2 * 2, FONT_HGT_SMALL, 0.6, 0.0, 0.0, 0.0)
				self:drawText(slotName, slotX + (self.slotWidth - textWid) / 2, 0 - FONT_HGT_SMALL, self.textColor.r, self.textColor.g, self.textColor.b, self.textColor.a, self.font);
			elseif item == draggedItem then
				item = nil
			end
			if item then
				local tex = item:getTexture()
				if tex then
					self:drawTexture(tex, slotX + (tex:getWidth() / 2), (self.height - tex:getHeight()) / 2, 1, 1, 1, 1)
					if item:isEquipped() then
						tex = self.equippedItemIcon
						self:drawTexture(tex, slotX + self.slotWidth - tex:getWidth() - 5, self.height - self.margins - tex:getHeight() - 5,1,1,1,1);
					end
				else
					-- Missing icon: vanilla would throw here every frame. Skip + log once.
					local ft = item.getFullType and item:getFullType() or "?"
					if not reported[ft] then
						reported[ft] = true
						print("[HotbarIconGuard] Hotbar item has no texture (icon failed to load); skipping draw: " .. tostring(ft) .. " name=" .. tostring(item:getName()))
					end
				end
			elseif slot.texture then
				self:drawTexture(slot.texture, slotX + slot.texture:getWidth() / 2, (self.height - slot.texture:getHeight()) / 2, 0.25, 1.0, 1.0, 1.0)
			end
			slotX = slotX + self.slotWidth + self.slotPad;
		end
	end

	print("[HotbarIconGuard] render override applied OK")
end

Events.OnGameBoot.Add(applyHotbarGuard)
