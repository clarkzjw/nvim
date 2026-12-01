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
