;;; config.el -*- lexical-binding: t; -*-

;; On Omarchy, the current Omarchy theme's colours (themes/omarchy-theme.el).
;; Elsewhere the same palette as Ghostty and kitty ("Doom One").
(let ((dir "/usr/share/omarchy/bin"))
  (when (file-directory-p dir)
    (add-to-list 'exec-path dir t)))    ; missing when started over SSH
(setq doom-theme (if (executable-find "omarchy") 'omarchy 'doom-one))

;; Same font as the terminals; sized like Ghostty on macOS and Rex on Linux.
(setq doom-font (font-spec :family "BlexMono Nerd Font"
                           :size (if (featurep :system 'macos) 13.0 11.0)))

;; Also for text that is proportional by default, like the Markdown preview, which
;; would otherwise fall back to a system sans-serif and be slightly larger.
(setq doom-variable-pitch-font doom-font
      doom-serif-font doom-font)
(custom-set-faces! '(variable-pitch-text :height 1.0))

(when (featurep :system 'macos)
  ;; Opened from Spotlight or the Dock, Emacs doesn't get the shell's PATH.
  (dolist (dir '("/opt/homebrew/bin" "~/.nix-profile/bin"))
    (let ((dir (expand-file-name dir)))
      (unless (member dir exec-path)
        (push dir exec-path)
        (setenv "PATH" (concat dir ":" (getenv "PATH"))))))

  ;; Windows opened by `e` come to the front with keyboard focus.
  (add-hook! 'server-after-make-frame-hook
    (defun +mir-focus-new-frame-h ()
      (when (display-graphic-p)
        (select-frame-set-input-focus (selected-frame))))))

;; Local to each machine, not synced.
(setq org-directory "~/notes/")

;; `SPC p D` adds every project directly inside these folders to `SPC p p`.
(setq projectile-project-search-path
      (if (featurep :system 'macos) '("~/dev" "~/personal/dev") '("~/dev")))

;; Prompts and notes are prose: no line numbers there.
(setq display-line-numbers-type t)
(remove-hook 'text-mode-hook #'display-line-numbers-mode)

;; Save file buffers in place while idle, so the scratchpad (`sp`) is never lost.
(setq auto-save-visited-interval 5
      auto-save-visited-predicate
      (lambda ()
        (and buffer-file-name
             (file-in-directory-p buffer-file-name "~/notes/"))))
(auto-save-visited-mode +1)

;; Frames come and go with emacsclient; don't ask before closing one.
(setq confirm-kill-emacs nil)

;; `SPC :` shows every style of key a command has, e.g. (SPC w d, C-x 0): the
;; `SPC` key, a plain Vim key and an Emacs key, the simplest of each. Stock shows
;; one key only. Commands that do the same thing share their keys.
(defvar +mir-equivalent-commands
  '(;; Windows
    (split-window-right evil-window-vsplit)
    (split-window-below evil-window-split)
    (other-window evil-window-next)
    (enlarge-window evil-window-increase-height)
    (shrink-window evil-window-decrease-height)
    (enlarge-window-horizontally evil-window-increase-width)
    (shrink-window-horizontally evil-window-decrease-width)
    ;; Files and undo
    (save-buffer basic-save-buffer)
    (undo evil-undo)
    (undo-redo evil-redo)
    ;; Copy, cut, paste (Emacs' "yank" is paste, Vim's is copy)
    (kill-ring-save evil-yank)
    (kill-region evil-delete)
    (kill-line evil-delete-line)
    (yank evil-paste-after)
    ;; Moving and searching
    (move-beginning-of-line evil-beginning-of-line)
    (back-to-indentation evil-first-non-blank)
    (move-end-of-line evil-end-of-line)
    (forward-word evil-forward-word-begin)
    (backward-word evil-backward-word-begin)
    (beginning-of-buffer evil-goto-first-line)
    (end-of-buffer evil-goto-line)
    (scroll-up-command evil-scroll-page-down)
    (scroll-down-command evil-scroll-page-up))
  "Groups of commands that do the same thing; aliases are found automatically.")

(defun +mir-command-keys (command)
  "Return the simplest `SPC', Vim and Emacs keys for COMMAND, as strings."
  (let ((leader (concat doom-leader-key " "))
        (alt-leader (concat doom-leader-alt-key " "))
        (commands (list command))
        keys best)
    ;; An alias also gets the keys of the command it stands for.
    (while (and (symbol-function command) (symbolp (symbol-function command)))
      (push (setq command (symbol-function command)) commands))
    (setq commands (append commands
                           (cl-find-if (lambda (group) (memq command group))
                                       +mir-equivalent-commands)))
    ;; Emacs' own picks first, so they win ties. Without any there are no keys.
    (when (setq keys (delq nil (mapcar (lambda (command)
                                         (where-is-internal command nil t))
                                       commands)))
      (setq keys (append keys (mapcan #'where-is-internal commands))))
    (dolist (key keys)
      (let* ((desc (string-remove-prefix "<normal-state> " (key-description key)))
             (desc (replace-regexp-in-string "\\`<\\([CMSs]-.\\)>" "\\1" desc))
             (style (cond ((string-prefix-p leader desc) 'leader)
                          ;; Other Evil states, menus, mouse, and repeats:
                          ;; `ESC x' is `M-x', `C-w' is the `SPC w' menu.
                          ((or (string-match-p "\\`\\(?:<\\|ESC \\|C-w .\\)\\|mouse\\|wheel" desc)
                               (string-prefix-p alt-leader desc))
                           nil)
                          ((string-match-p "\\`[ACHMSs]-." desc) 'emacs)
                          (t 'vim)))
             ;; Short keys first; awkward ones last.
             (rank (+ (length desc)
                      (if (string-match-p (if (eq style 'leader) "[CMS]-" "C-[_@?]")
                                          desc)
                          100 0))))
        (when (and style
                   (or (null (alist-get style best))
                       (< rank (car (alist-get style best)))))
          (setf (alist-get style best) (cons rank desc)))))
    (delq nil (mapcar (lambda (style) (cdr (alist-get style best)))
                      '(leader vim emacs)))))

(after! marginalia
  (define-advice marginalia-annotate-binding (:around (fn cand) +mir-all-keys)
    (let* ((command (intern-soft cand))
           (keys (and (commandp command) (+mir-command-keys command))))
      (if keys
          (concat " (" (mapconcat (lambda (key) (propertize key 'face 'marginalia-key))
                                  keys ", ")
                  ")")
        (funcall fn cand)))))

;; `SPC m p` previews Markdown in a split on the right, refreshed on save, and
;; closes it again; `SPC m P` opens the preview in the browser.
(after! markdown-mode
  (setq markdown-split-window-direction 'right)
  ;; Stock exports to FILE.html next to FILE.md, then deletes it: that would
  ;; destroy a real FILE.html, so export to the temporary directory instead.
  (define-advice markdown-live-preview-get-filename (:override () +mir-temp-file)
    (expand-file-name
     (format "markdown-preview-%s.html" (md5 (or buffer-file-name (buffer-name))))
     temporary-file-directory))
  (defun +mir-markdown-preview ()
    "Toggle the side-by-side preview, closing its window when turned off."
    (interactive)
    (if (not (bound-and-true-p markdown-live-preview-mode))
        (markdown-live-preview-mode 1)
      (let ((window (and (buffer-live-p markdown-live-preview-buffer)
                         (get-buffer-window markdown-live-preview-buffer))))
        (markdown-live-preview-mode -1)
        (when (and (window-live-p window) (not (eq window (selected-window))))
          (delete-window window)))))
  (map! :map (markdown-mode-map gfm-mode-map)
        :localleader
        :desc "Preview side by side" "p" #'+mir-markdown-preview
        :desc "Preview in browser" "P" #'markdown-preview))

;; Table borders in that preview only, not on web pages opened in eww. CSS has no
;; say here; the browser preview uses GitHub's.
(after! shr
  (define-advice shr-tag-table (:around (fn dom) +mir-markdown-borders)
    (if (not (string-match-p "/markdown-preview-[0-9a-f]+\\.html"
                             (or (plist-get (bound-and-true-p eww-data) :url) "")))
        (funcall fn dom)
      (let ((shr-table-vertical-line ?│)
            (shr-table-horizontal-line ?─)
            (shr-table-corner ?┼)
            ;; Monospaced, so the lines meet.
            (shr-current-font 'fixed-pitch))
        ;; Rows directly in the table: shr nests a table with a separate header
        ;; and body inside another one, which would draw a second box.
        (funcall fn (append (list 'table (dom-attributes dom))
                            (dom-by-tag dom 'tr)))))))
