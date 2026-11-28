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

-- Insertモードを抜けたらIMEを半角英数（オフ）にする（Windowsのみ・外部ツール不要）
if jit.os == "Windows" then
  local ok, ffi = pcall(require, "ffi")
  if ok then
    ffi.cdef([[
      void* GetForegroundWindow(void);
      void* ImmGetDefaultIMEWnd(void* hwnd);
      intptr_t SendMessageW(void* hwnd, unsigned int msg, uintptr_t wparam, intptr_t lparam);
    ]])
    local imm = ffi.load("imm32")
    local user = ffi.load("user32")
    local WM_IME_CONTROL = 0x283
    local IMC_SETOPENSTATUS = 0x6

    vim.api.nvim_create_autocmd("InsertLeave", {
      callback = function()
        local ime = imm.ImmGetDefaultIMEWnd(user.GetForegroundWindow())
        if ime ~= nil then
          user.SendMessageW(ime, WM_IME_CONTROL, IMC_SETOPENSTATUS, 0)
        end
      end,
    })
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
