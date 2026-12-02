vim.api.nvim_create_autocmd("FileType", {
	pattern = { "robot", "resource" },
	callback = function(event)
		local root = vim.fs.root(event.buf, { "robot.toml", "pyproject.toml", "requirements.txt", ".git" })
		local cmd = { vim.fn.exepath("robotcode"), "language-server", "--stdio" }

		if root then
			local python = root .. "/.venv/bin/python"
			if vim.fn.executable(python) == 1 and vim.fn.executable(root .. "/.venv/bin/robotcode") == 1 then
				local probe = vim.system({
					python,
					"-c",
					"from importlib.util import find_spec; raise SystemExit(find_spec('robotcode.language_server') is None)",
				}):wait(1000)
				if probe.code == 0 then
					cmd = { python, "-m", "robotcode.cli", "language-server", "--stdio" }
				elseif cmd[1] ~= "" then
					vim.notify_once(
						"RobotCode LSP: project virtualenv has no usable language server; using robotcode on PATH",
						vim.log.levels.WARN
					)
				end
			end
		end

		if cmd[1] == "" then
			vim.notify("RobotCode LSP: no usable language server in the project virtualenv or on PATH", vim.log.levels.ERROR)
			return
		end

		root = root or vim.fs.dirname(vim.api.nvim_buf_get_name(event.buf))
		vim.lsp.start({
			name = "robotcode",
			cmd = cmd,
			cmd_cwd = root,
			root_dir = root,
			get_language_id = function()
				return "robotframework"
			end,
		}, { bufnr = event.buf })
	end,
})
