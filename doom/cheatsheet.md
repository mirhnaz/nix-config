# Doom Emacs cheat sheet

Keys are for normal mode (`Esc`) unless noted. Open this file with `SPC f p`.

## Move

| Want | Vim key | Usual key that also works |
|---|---|---|
| Start of line | `0` | `Home` |
| First word of the line | `^` | |
| End of line | `$` | `End` |
| Next word | `w` (`e` for end of word) | `Ctrl/Alt-Right` |
| Previous word | `b` | `Ctrl/Alt-Left` |
| Type before the first word | `I` | |
| Type after the last word | `A` | |

## Select

| Want | Key |
|---|---|
| By character | `v`, then move |
| By word | `v`, then `e` or `b` (repeat to extend) |
| Whole lines | `V`, then `j` / `k` |
| Block (columns) | `Ctrl-v`, then move |

## Copy and cut

| Want | Copy | Cut |
|---|---|---|
| Selection | `y` | `d` |
| Line | `yy` | `dd` |
| 3 lines | `3yy` | `3dd` |
| Word under the cursor | `yiw` | `diw` |

These use the system clipboard. `d` and `x` replace what was last copied.

## Paste

| Want | Key |
|---|---|
| After / before the cursor | `p` / `P` |
| A `yy` or `dd` line, below / above | `p` / `P` |
| Text from another app on its own line, below | `o` `Esc` `p` |
| Text from another app on its own line, above | `O` `Esc` `p` |
| Same, if that leaves an extra blank line | `u` to undo, then `0` `P` |
| While typing (insert mode) | `Ctrl-r` then `+` |

## Undo

| Want | Key |
|---|---|
| Undo / redo | `u` / `Ctrl-r` |

## Windows

| Want | Key |
|---|---|
| Split side by side | `SPC w v` |
| Split top and bottom | `SPC w s` |
| Split and move into the new window | `SPC w V` / `SPC w S` |
| Close | `SPC w d` |
| Move between | `SPC w h/j/k/l` |
| Balance sizes | `SPC w =` |
| Switch between side by side and top/bottom | `C-x w t` |
| Swap with the next window | `SPC w x` |
| Undo the last layout change | `SPC w u` |

## Files and buffers

| Want | Key |
|---|---|
| Save | `SPC f s` |
| Find a file | `SPC .` |
| Find a file in the project | `SPC SPC` |
| Next / previous buffer | `SPC b n` / `SPC b p` |

## Markdown

| Want | Key |
|---|---|
| Show / hide the preview on the right | `SPC m p` |
| Refresh the preview | Save (`SPC f s`) |
| Preview in the browser | `SPC m P` |

## Find a shortcut

| Want | Key |
|---|---|
| Search commands and see their `SPC`, Vim and Emacs keys | `SPC :` |
| Browse a menu | `SPC`, then pause |
| Search all key bindings | `SPC h b b` |
| See every key for a command | `SPC h f` |
