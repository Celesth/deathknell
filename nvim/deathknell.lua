-- deathknell: select the matugen-generated Neovim colorscheme in LazyVim.
-- Installed to ~/.config/nvim/lua/plugins/deathknell.lua by scripts/matugen.sh.
-- The palette itself lives in ~/.config/nvim/colors/deathknell.lua and is
-- rewritten with the wallpaper; this watcher reloads it in open Neovim sessions.
local theme_name = "deathknell"
local config_dir = vim.fn.stdpath("config")
local colors_dir = config_dir .. "/colors"
local theme_file = colors_dir .. "/" .. theme_name .. ".lua"

local function load_theme()
  if vim.fn.filereadable(theme_file) == 1 then
    vim.cmd.colorscheme(theme_name)
  else
    require("tokyonight").load()
  end
end

local function watch_theme()
  local uv = vim.uv or vim.loop
  if not uv or not uv.new_fs_event then
    return
  end
  if vim.fn.isdirectory(colors_dir) == 0 then
    vim.fn.mkdir(colors_dir, "p")
  end
  local timer = uv.new_timer()
  local function reload()
    if vim.g.colors_name == theme_name then
      pcall(vim.cmd.colorscheme, theme_name)
    end
  end
  local function schedule_reload()
    if timer then
      timer:stop()
      timer:start(80, 0, vim.schedule_wrap(reload))
    else
      vim.schedule(reload)
    end
  end
  local watchers = {}
  local function watch(path, filter)
    local watcher = uv.new_fs_event()
    if not watcher then
      return
    end
    local ok = watcher:start(path, {}, function(err, filename)
      if err then
        return
      end
      if not filter or filter(filename) then
        schedule_reload()
      end
    end)
    if ok then
      watchers[#watchers + 1] = watcher
    else
      watcher:close()
    end
  end
  -- In-place writes fire on the file; atomic replace/recreate fires on the dir.
  if vim.fn.filereadable(theme_file) == 1 then
    watch(theme_file)
  end
  watch(colors_dir, function(filename)
    return filename == nil or filename == theme_name .. ".lua"
  end)
  if #watchers == 0 then
    if timer then
      timer:close()
    end
    return
  end
  vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = function()
      for _, watcher in ipairs(watchers) do
        pcall(function()
          watcher:stop()
          watcher:close()
        end)
      end
      if timer then
        timer:stop()
        timer:close()
      end
    end,
  })
end

return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = load_theme,
    },
    init = function()
      watch_theme()
    end,
  },
}
