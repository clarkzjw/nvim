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

### Roam knowledge base

Org's built-in roam extension stores linked notes under
`~/Dropbox/Documents/Org/knowledge`. Telescope searches titles and aliases;
notes get unique IDs, and the index and backlinks update when files are saved.

To create a note:

1. In normal mode, press `\omf`, type a new title, then press Enter when no
   existing note matches. Option-Enter uses the typed title even if notes match.
2. Choose **d — Note** or **t — Topic / index**.
3. At the `folder` prompt, enter a relative folder such as
   `networking/satellite`; Enter accepts `general`. Nested folders are created
   automatically. Filenames contain a title slug and unique ID.
4. Write the note, then press Esc and `\ow` to finish the capture (`\ok` cancels).

Note templates start with Notes, Sources, and Related notes sections. Topic
templates start with Overview, Subtopics, and Related topics. Build a hierarchy
by inserting links to child notes under Subtopics with `\omi`. Use headings for
detail within a note. Links use IDs, so they do not depend on heading text or
line numbers. Save with `:w` after editing links so backlinks are indexed.

The leader is `\`; these shortcuts are used in normal mode:

| Shortcut | Action |
| --- | --- |
| `\omh` | Open the knowledge-base home index |
| `\omf` | Find or create a note by title |
| `\omi` | Insert a link to an existing or new note |
| `\oml` | Toggle the backlinks panel on the right |
| `\omc` | Capture into an existing or new note |
| `\oma` | Add an alias to the current note |
| `\omt` | Add tags to the current note |
| `\omx` | Extract the current heading/subtree to a new file (defaults to `extracted/`) |
| `\omw` | Move the current subtree into another note |
| `\omdt` | Open today's daily note under `knowledge/daily/` |
| `\omj` | Capture an entry into today's daily note |
| `Enter` / `gx` | Follow a link |
| `Ctrl-o` | Jump back to the previous location |

The backlinks panel lists incoming links; Enter opens one, `r` refreshes, and
Esc closes the panel. `:Org roam_db_sync` refreshes the index manually, and
`:help org-extensions-roam` opens the roam manual.

#### Automatic directory indexes

`lua/config/org_index.lua` maintains `knowledge/index.org` and an `index.org`
in each included subdirectory. Each index lists its direct subtopics and `.org`
notes, sorted by title, with a link back to its parent. Indexes are roam nodes;
links use IDs when available and relative file paths for ordinary Org files.
Hidden folders and roam-excluded paths (such as attachments under `data/`) are
skipped.

Indexes refresh at startup, after Org file saves, on focus, and every two seconds
while Neovim is open. The periodic refresh also detects additions, deletions,
renames, and title changes made by Dropbox or external tools. Press `\omh` to
open the root index, or run `:OrgIndexRefresh` to refresh immediately.
If the knowledge directory is deleted to start over, the next refresh recreates
the directory and a fresh home index, and removes deleted notes from the roam
index. Restart Neovim or use `:OrgIndexRefresh` to initialize the empty base.

The generated listing is between `# BEGIN AUTO-INDEX` and `# END AUTO-INDEX`.
Put your own overview, explanations, or curated links outside those markers;
that content is preserved. Existing indexes get the generated section appended.
An index with unsaved edits is refreshed after you save it. Folder indexes are
automatic; Topic notes can still hold curated links across different folders.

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
