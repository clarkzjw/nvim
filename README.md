# NeoVim Configuration

## Setup

On macOS or an apt-based Linux distribution, run:

```sh
./setup.sh
```

The script installs Neovim, the configured language servers and command-line
tools, vim-plug, all plugins, and the Treesitter parsers used by `init.vim`.
macOS uses Homebrew and also installs BasicTeX, Skim, and a Nerd Font. Linux uses
only `apt` for system packages and skips those macOS-specific applications;
install a TeX distribution, `latexmk`, and a PDF viewer separately if VimTeX
support is needed.

## Org notes and agenda

[org.nvim](https://org-nvim.com/manual/org-installation.html) provides Org editing,
an agenda, and capture support (Neovim 0.11+). For an existing installation, run
`:PlugInstall` and restart Neovim; `./setup.sh` also installs it.

Notes are stored in `/Users/clarkzjw/Dropbox/Documents/Org`. Open an `.org` file
there to get started. The agenda includes all `.org` files recursively in that
directory, and captures default to `refile.org` inside it. These paths are
configured in the `org.setup` block in `init.vim`.

The date picker starts weeks on Sunday. `lua/config/org_calendar.lua` customizes
the calendar grid and mouse selection because org.nvim currently hardcodes Monday.

- `:Org agenda` opens the agenda dispatcher. Agenda views open in a bottom-half
  split, preserving your notes and the Neo-tree sidebar above. Press `q` to close
  the agenda and return to your notes. `lua/config/org_agenda.lua` preserves the
  layout instead of using Org's built-in split mode, which closes other windows.
- `:Org capture` starts a capture.
- The Task capture template (`\oc`, then `t`) records the exact source line,
  for example `[[file:~/Dropbox/Documents/Org/tasks.org::18][tasks.org:18]]`.
  New tasks are inserted first under `* Tasks` in `refile.org`, with a local
  timestamp including seconds, such as `[2026-12-01 Tue 14:30:45]`.
  Source links open in the current editing window, keeping Neo-tree intact.
  Line-number links retain the recorded number, so edits above that line can
  shift the original content. Older captures keep their heading-based links.
- `<CR>` or `gx` follows the link under the cursor in normal mode.
- `<Tab>` folds or unfolds a heading in normal mode.
- On a list item, `<M-S-CR>` (Option-Shift-Enter) inserts a new checkbox item.
  In normal mode, `<C-Space>` toggles a checkbox; `4<C-Space>` adds or removes
  a checkbox on an existing bullet item.
- Org-aware completion uses the existing nvim-cmp menu (`<C-Space>` to trigger).
- `:checkhealth org` checks the installation and optional external tools.
- `:help org` opens the plugin manual.

## Image preview

Opening a PNG, JPG, JPEG, or PDF file from Neo-tree displays it in Neovim. This
requires a terminal that supports the Kitty graphics protocol, such as Kitty,
Ghostty, or WezTerm. The image data is transferred through the terminal when
Neovim is running over SSH, so the image file does not need to exist locally.

Run `:checkhealth snacks` to diagnose terminal image support. When using tmux,
Snacks enables passthrough for the current pane automatically; tmux 3.3 or newer
is recommended.

## Typst browser preview controls

`browser/typst-preview-controls.user.js` adds a persistent toolbar to Tinymist's
continuous document preview: current/total pages, previous/next page, jump to
page, zoom, and fit width. Page counts come from the renderer's document metadata,
so they also work with partial rendering. Zoom percentages are relative to fit
width. Live updates and source/preview navigation continue to use Tinymist.

Install it once in your browser:

1. Install **Tampermonkey** or **Violentmonkey** (available for Chrome and Vivaldi).
2. Open the extension's dashboard and choose **Create a new script** (the `+`
   button in Violentmonkey).
3. Replace the template with the contents of
   `~/.config/nvim/browser/typst-preview-controls.user.js`, then save.
4. Open `vivaldi://extensions` (or `chrome://extensions`), select the userscript
   extension's **Details**, and enable **Allow User Scripts**. This browser
   permission is separate from enabling the individual script in the dashboard.
   Older versions may require extension **Developer mode** instead. Ensure the
   extension's **Site access** allows the localhost preview page.
5. Reload the existing Tinymist preview tab, or run `:TypstPreview` in Neovim.

The script matches `http://127.0.0.1/*` and `http://localhost/*` on any port, and
only activates when it finds Tinymist's preview elements. It targets Tinymist's
v0.15.2 frontend API. No Neovim reload or Tinymist rebuild is needed. To change
the toolbar later, edit the installed script in the extension and refresh the
preview tab; changing the repository file alone does not update the installed copy.

### Violentmonkey / Vivaldi troubleshooting

- **No toolbar:** Check **Allow User Scripts** and **Site access** on Violentmonkey's
  extension Details page, make sure both Violentmonkey and the script are enabled,
  and reload the preview tab. Clicking Violentmonkey on that tab should list
  **Tinymist document preview controls** as a matching script.
- **Toolbar shows `—` and disabled controls:** Set the script's **Inject into**
  setting to **page**, not **content**. The `@inject-into page` metadata specifies
  this for Violentmonkey; `@sandbox raw` specifies page context for Tampermonkey.
  Access to the page's renderer objects is required to read the total page count.
- **Updated the file but nothing changed:** Copy the updated file into the
  extension's script editor, save it, and reload the preview page.
