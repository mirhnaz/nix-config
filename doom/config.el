;;; config.el -*- lexical-binding: t; -*-

;; Same palette as Ghostty and kitty on macOS ("Doom One").
(setq doom-theme 'doom-one)

;; Local to each machine, not synced.
(setq org-directory "~/notes/")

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
