-- 背景半透明
vim.api.nvim_set_hl(0, "Normal", { bg = "NONE" })
vim.api.nvim_set_hl(0, "NormalFloat", { bg = "NONE" })
vim.api.nvim_set_hl(0, "NormalNC", { bg = "NONE" })

-- 行番号表示
vim.opt.number = true

-- 24bitカラー（barbar等に必要）
vim.opt.termguicolors = true

-- インデント設定
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.smartindent = true

-- Insert以外のモードではIMEを半角英数（オフ）にする（Windowsのみ・外部ツール不要）
if jit.os == "Windows" then
  local ok, ffi = pcall(require, "ffi")
  if ok then
    ffi.cdef([[
      void* GetForegroundWindow(void);
      void* ImmGetDefaultIMEWnd(void* hwnd);
      intptr_t SendMessageTimeoutW(void* hwnd, unsigned int msg, uintptr_t wparam, intptr_t lparam,
                                   unsigned int flags, unsigned int timeout, uintptr_t* result);
    ]])
    local imm = ffi.load("imm32")
    local user = ffi.load("user32")
    local WM_IME_CONTROL = 0x283
    local IMC_GETOPENSTATUS = 0x5
    local IMC_SETOPENSTATUS = 0x6
    local SMTO_ABORTIFHUNG = 0x2

    -- IMEウィンドウへ送信。相手が固まっていても最大50msで戻る
    local function ime_send(ime, wparam, lparam)
      local result = ffi.new("uintptr_t[1]")
      if user.SendMessageTimeoutW(ime, WM_IME_CONTROL, wparam, lparam, SMTO_ABORTIFHUNG, 50, result) == 0 then
        return nil
      end
      return tonumber(result[0])
    end

    -- 指定ウィンドウのIMEがオンならオフにする
    local function ime_off(hwnd)
      local ime = imm.ImmGetDefaultIMEWnd(hwnd)
      if ime ~= nil and ime_send(ime, IMC_GETOPENSTATUS, 0) ~= 0 then
        ime_send(ime, IMC_SETOPENSTATUS, 0)
      end
    end

    vim.api.nvim_create_autocmd("InsertLeave", {
      callback = function() ime_off(user.GetForegroundWindow()) end,
    })

    -- ノーマルモード等でIMEがオンにされても戻す。
    -- nvimが載っているウィンドウが前面にある間だけ動かし、他アプリのIMEには触れない
    local term_hwnd = user.GetForegroundWindow()
    local focused = true
    vim.api.nvim_create_autocmd("FocusGained", {
      callback = function()
        focused = true
        term_hwnd = user.GetForegroundWindow()
      end,
    })
    vim.api.nvim_create_autocmd("FocusLost", {
      callback = function() focused = false end,
    })

    -- IMEを触らないモード: Insert / Replace / ターミナル入力
    local ime_free_modes = { i = true, R = true, t = true }
    local timer = vim.uv.new_timer()
    timer:start(100, 100, vim.schedule_wrap(function()
      if not focused or ime_free_modes[vim.api.nvim_get_mode().mode:sub(1, 1)] then
        return
      end
      local fg = user.GetForegroundWindow()
      if fg == term_hwnd then
        ime_off(fg)
      end
    end))
  end
end

-- 自動保存
vim.opt.autowriteall = true
vim.api.nvim_create_autocmd({ "InsertLeave", "TextChanged", "FocusLost" }, {
  pattern = "*",
  callback = function(args)
    local buf = args.buf
    if vim.bo[buf].modified and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= "" then
      vim.api.nvim_buf_call(buf, function() vim.cmd("silent! write") end)
    end
  end,
})
