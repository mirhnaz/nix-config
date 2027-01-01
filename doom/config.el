;;; config.el -*- lexical-binding: t; -*-

;; Same palette as Ghostty and kitty on macOS ("Doom One").
(setq doom-theme 'doom-one)

;; Same font and sizes as the terminals on each machine.
(setq doom-font (font-spec :family "BlexMono Nerd Font"
                           :size (if (featurep :system 'macos) 13.0 12.0)))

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

;; `SPC :` shows one key per command; make it the `SPC` one when there is one
;; (stock picks `C-x 0` over `SPC w d`). Emacs commands whose `SPC` key runs an
;; equivalent command show that key.
(defvar +mir-equivalent-commands
  '((split-window-right . evil-window-vsplit)
    (split-window-horizontally . evil-window-vsplit)
    (split-window-below . evil-window-split)
    (split-window-vertically . evil-window-split)
    (save-buffer . basic-save-buffer)))

(defun +mir-leader-key (command)
  "Return the simplest `SPC' key for COMMAND as a string, or nil."
  (let ((regexp (concat "\\`\\(?:<normal-state> \\)?\\("
                        (regexp-quote doom-leader-key) " .+\\)"))
        best best-rank)
    (dolist (key (where-is-internal
                  (alist-get command +mir-equivalent-commands command))
                 best)
      (let ((desc (key-description key)))
        (when (string-match regexp desc)
          (let* ((desc (match-string 1 desc))
                 ;; Short keys first, ones with Ctrl/Alt/Shift modifiers last.
                 (rank (+ (length desc)
                          (if (string-match-p "[CMS]-" desc) 100 0))))
            (when (or (null best) (< rank best-rank))
              (setq best desc best-rank rank))))))))

(after! marginalia
  (define-advice marginalia-annotate-binding (:around (fn cand) +mir-prefer-leader)
    (let* ((command (intern-soft cand))
           (key (and (commandp command) (+mir-leader-key command))))
      (if key
          (concat " (" (propertize key 'face 'marginalia-key) ")")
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
