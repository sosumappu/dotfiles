local utils = require("_.utils")

utils.plaintext()

vim.wo.conceallevel = 2
vim.wo.spell = true

local function map(key, cmd, desc)
	vim.keymap.set("n", key, cmd, { buf = 0, silent = true, desc = desc })
end

map("<localleader>ll", "<Plug>(VimtexCompile)", "[L]aTeX comp[i]le toggle")
map("<localleader>lv", "<Plug>(VimtexView)", "[L]aTeX [v]iew PDF")
map("<localleader>lk", "<Plug>(VimtexStop)", "[L]aTeX stop compiler")
map("<localleader>lK", "<Plug>(VimtexStopAll)", "[L]aTeX stop all compilers")
map("<localleader>le", "<Plug>(VimtexErrors)", "[L]aTeX [e]rrors")
map("<localleader>lt", "<Plug>(VimtexTocOpen)", "[L]aTeX [t]able of contents")
map("<localleader>lc", "<Plug>(VimtexClean)", "[L]aTeX [c]lean aux files")
map("<localleader>lC", "<Plug>(VimtexClean!)", "[L]aTeX [C]lean all output")
map("<localleader>li", "<Plug>(VimtexInfo)", "[L]aTeX [i]nfo")
map("<localleader>lq", "<Plug>(VimtexLog)", "[L]aTeX [q] log")
map("<localleader>lx", "<Plug>(VimtexReload)", "[L]aTeX reload")

local function clean(s)
	return vim.trim((s or ""):gsub("[{}]", ""):gsub("%s+", " "))
end

local function cite_picker()
	local bib = vim.fn.expand("~/sync/bibliography/library.bib")
	if vim.fn.filereadable(bib) == 0 then
		utils.notify("Bibliography not found: " .. bib)
		return
	end

	local entries = require("vimtex.parser.bib").parse(bib)
	if vim.tbl_isempty(entries) then
		utils.notify("No entries in: " .. bib)
		return
	end

	local lines = {}
	local keys = {}
	for _, e in ipairs(entries) do
		local author = clean(e.author):sub(1, 40)
		local year = clean(e.year):match("%d%d%d%d") or clean(e.date):match("%d%d%d%d") or ""
		local line = string.format("%-24s │ %-40s │ %-4s │ %s", e.key, author, year, clean(e.title))
		table.insert(lines, line)
		keys[line] = e.key
	end

	vim.fn["fzf#run"](vim.fn["fzf#wrap"]("bibliography", {
		source = lines,
		sink = function(line)
			local key = keys[line]
			if key then
				vim.api.nvim_put({ "\\cite{" .. key .. "}" }, "c", true, true)
			end
		end,
		options = { "--prompt", "Bibliography> ", "--no-multi", "--no-preview" },
	}, false))
end

map("<localleader>lb", cite_picker, "[L]aTeX [b]ibliography (insert \\cite)")

local preview_process = nil

local function stop_preview()
	if preview_process then
		preview_process:kill("sigterm")
		preview_process:wait(500)
		preview_process = nil
	end
end

map("<localleader>lp", function()
	if preview_process then
		utils.notify("Preview server is already running.")
		return
	end

	local dir = vim.fn.expand("%:p:h")
	local port = vim.env.LATEX_PREVIEW_PORT or "8080"

	preview_process = vim.system({ "python3", "-m", "http.server", port, "--directory", dir })
	utils.notify("Serving PDF directory at http://localhost:" .. port)

	vim.api.nvim_create_autocmd({ "BufUnload", "BufDelete" }, {
		buffer = vim.api.nvim_get_current_buf(),
		callback = stop_preview,
	})
end, "[L]aTeX HTTP [P]review server (for iPad/SSH)")
