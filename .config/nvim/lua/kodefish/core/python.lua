local M = {}

-- Function to dynamically find Python executable based on project setup
function M.get_python_path(root)
	local cwd = root or vim.fn.getcwd()

	-- Check for UV workspace (uv.lock at root)
	if vim.fn.filereadable(cwd .. "/uv.lock") == 1 then
		local uv_python = cwd .. "/.venv/bin/python"
		if vim.fn.executable(uv_python) == 1 then
			return uv_python
		end
	end

	-- Check for Pixi (pixi.lock or .pixi directory)
	if vim.fn.filereadable(cwd .. "/pixi.lock") == 1 or vim.fn.isdirectory(cwd .. "/.pixi") == 1 then
		-- Pixi can have multiple environments, try common ones
		local pixi_envs = {
			cwd .. "/.pixi/envs/default/bin/python",
			cwd .. "/.pixi/envs/dev/bin/python",
		}
		for _, pixi_python in ipairs(pixi_envs) do
			if vim.fn.executable(pixi_python) == 1 then
				return pixi_python
			end
		end
	end

	-- Check for devcontainer (usually in .devcontainer)
	if vim.fn.isdirectory(cwd .. "/.devcontainer") == 1 then
		-- In devcontainer, Python is usually on the PATH
		if vim.fn.executable("python") == 1 then
			return "python"
		end
	end

	-- Check for standard venv
	local venv_python = cwd .. "/.venv/bin/python"
	if vim.fn.executable(venv_python) == 1 then
		return venv_python
	end

	-- Fallback to system python
	return "python3"
end

local function pyproject_has(dir, section)
	local f = io.open(dir .. "/pyproject.toml", "r")
	if not f then
		return false
	end
	local content = f:read("*a")
	f:close()
	return content:find("%[tool%." .. section .. "[%].]") ~= nil
end

-- Decide which type checker a python buffer should use, based on the nearest project config:
--   pyrightconfig.json / [tool.pyright] / [tool.basedpyright] -> "basedpyright"
--   ty.toml / [tool.ty]                                        -> "ty"
-- Projects that configure neither default to basedpyright.
-- Returns the checker name and the root directory the LSP should use.
function M.type_checker(bufnr)
	local path = vim.api.nvim_buf_get_name(bufnr)
	if path == "" then
		path = vim.fn.getcwd() .. "/_"
	end
	for dir in vim.fs.parents(path) do
		if vim.uv.fs_stat(dir .. "/pyrightconfig.json") or pyproject_has(dir, "pyright") or pyproject_has(dir, "basedpyright") then
			return "basedpyright", dir
		end
		if vim.uv.fs_stat(dir .. "/ty.toml") or pyproject_has(dir, "ty") then
			return "ty", dir
		end
	end
	local root = vim.fs.root(bufnr, { "uv.lock", "pyproject.toml", "setup.py", ".git" }) or vim.fs.dirname(path)
	return "basedpyright", root
end

-- Read the project's own pyright config as a table (pyrightconfig.json wins over pyproject.toml,
-- like in pyright itself). [tool.basedpyright] is preferred over [tool.pyright].
local function read_pyright_config(root)
	local json_path = root .. "/pyrightconfig.json"
	if vim.uv.fs_stat(json_path) then
		local f = io.open(json_path, "r")
		if not f then
			return nil
		end
		local ok, cfg = pcall(vim.json.decode, f:read("*a"))
		f:close()
		return ok and cfg or nil
	end
	if not (pyproject_has(root, "pyright") or pyproject_has(root, "basedpyright")) then
		return nil
	end
	local script = [[
import json, sys, tomllib
tool = tomllib.load(open(sys.argv[1], "rb")).get("tool", {})
print(json.dumps(tool.get("basedpyright") or tool.get("pyright") or {}))
]]
	local res = vim.system({ "python3", "-I", "-c", script, root .. "/pyproject.toml" }, { text = true }):wait()
	if res.code ~= 0 then
		return nil
	end
	local ok, cfg = pcall(vim.json.decode, res.stdout)
	return ok and cfg or nil
end

-- basedpyright always uses its stricter "recommended" mode for projects that ship a pyright
-- config without a typeCheckingMode, and ignores editor settings in that case. To match CI's
-- pyright, write a git-ignored (globally, see ~/.config/git/ignore) copy of the project config
-- with typeCheckingMode = "standard" added. It's a copy rather than an "extends", because a
-- typeCheckingMode in the extending file resets the rule levels the base config sets.
-- Regenerated on every server start. Returns the path for basedpyright.analysis.configFilePath, or nil.
local LOCAL_CONFIG = ".basedpyright.local.json"

function M.basedpyright_standard_config(root)
	local cfg = read_pyright_config(root)
	if not cfg then
		return nil
	end
	if cfg.typeCheckingMode == nil then
		cfg.typeCheckingMode = "standard"
	end
	local path = root .. "/" .. LOCAL_CONFIG
	local content = vim.json.encode(cfg)
	local f = io.open(path, "r")
	local existing = f and f:read("*a")
	if f then
		f:close()
	end
	if existing ~= content then
		f = io.open(path, "w")
		if not f then
			return nil
		end
		f:write(content)
		f:close()
	end
	return path
end

return M
