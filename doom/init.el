;;; init.el -*- lexical-binding: t; -*-

;; Doom modules, shared by macOS and Omarchy (linked by home-manager/doom.nix).
;; Run `doom sync` after editing this file or packages.el, then restart the
;; daemon: emacsclient -e '(kill-emacs)'
;;
;; `evil` is deliberately off: standard Emacs keys, with Doom's leader on C-c
;; instead of SPC.

(doom! :completion
       (corfu +orderless)
       vertico

       :ui
       doom
       dashboard
       hl-todo
       modeline
       (popup +defaults)
       vc-gutter
       workspaces

       :editor
       ;;(evil +everywhere)
       file-templates
       fold
       snippets
       (whitespace +guess +trim)

       :emacs
       dired
       electric
       tramp
       undo
       vc

       :checkers
       syntax

       :tools
       (eval +overlay)
       lookup
       magit

       :os
       (:if (featurep :system 'macos) macos)
       tty                 ; clipboard and mouse support in the terminal

       :lang
       emacs-lisp
       markdown
       nix
       org
       sh

       :config
       (default +bindings +smartparens))
