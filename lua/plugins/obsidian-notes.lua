local imgTypes = { png = true, jpg = true, jpeg = true, gif = true, webp = true, bmp = true, avif = true, svg = true }

local function pasteImage()
	if vim.fn.system("wl-paste --list-types"):match "image/" then
		return vim.cmd "Obsidian paste_img"
	end
	local src = vim.trim(vim.split(vim.fn.getreg "+", "\n")[1]):gsub("^file://", "")
	local ext = (src:match "%.(%w+)$" or src:match "%.(%w+)[?#]" or ""):lower()
	if not imgTypes[ext] then
		return vim.cmd 'normal! "+p'
	end
	local name = string.format("Pasted image %s.%s", os.date "%Y%m%d%H%M%S", ext)
	local dest = require("obsidian.api").resolve_attachment_path(name)
	vim.fn.mkdir(vim.fs.dirname(dest), "p")
	local ok
	if src:match "^https?://" then
		ok = vim.system({ "curl", "-fsSL", "-o", dest, src }):wait().code == 0
	else
		ok = vim.uv.fs_copyfile(vim.fs.normalize(vim.uri_decode(src)), dest)
	end
	if not ok then
		return vim.notify("image paste failed: " .. src, vim.log.levels.ERROR)
	end
	vim.api.nvim_put({ string.format("![[assets/%s]]", name) }, "c", true, true)
end

return {
	"obsidian-nvim/obsidian.nvim",
	version = "*",
	lazy = true,
	ft = "markdown",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"folke/snacks.nvim",
	},
	keys = {
		{ "<leader>p", pasteImage, ft = "markdown", desc = "Paste image/attachment" },
	},

	config = function(_, opts)
		require("obsidian").setup(opts)
		-- inline image rendering over kitty 
		require("snacks").setup {
			image = {
				resolve = function(path, src)
					local api = require "obsidian.api"
					if api.path_is_note(path) then
						return api.resolve_attachment_path(vim.fs.basename(src))
					end
				end,
			}
		}
	end,
	opts = {
		workspaces = {
			{ name = "obsidian-notes", path = "~/work/obsidian-notes" },
		},
		log_level = vim.log.levels.INFO,
		completion = {
			nvim_cmp = true,
			min_chars = 2
		},
		---@param url string
		follow_url_func = function(url)
			-- for linux
			vim.fn.jobstart({"xdg-open", url})
		end,

		attachments = {
			folder = "assets",
			img_text_func = function(path)
				return string.format("![[assets/%s]]", vim.fs.basename(tostring(path)))
			end,
			confirm_img_paste = false,
		}
	},
}
