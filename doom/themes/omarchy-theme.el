;;; omarchy-theme.el --- the current Omarchy theme's colours -*- lexical-binding: t; no-byte-compile: t; -*-

;; Reads colors.toml of whichever Omarchy theme is active each time it is loaded,
;; so loading it again (`SPC h t', omarchy) picks up a new one. Omarchy's theme-set
;; hook (omarchy/omarchy/hooks/theme-set.d/20-emacs) does that automatically. Asks
;; the `omarchy' command rather than reading its state files, which move between
;; releases.

(require 'doom-themes)

(defun +omarchy-command (&rest args)
  "Return the output of `omarchy' ARGS, or nil if it fails."
  (with-temp-buffer
    (when (eq 0 (ignore-errors
                  (apply #'call-process "omarchy" nil '(t nil) nil args)))
      (let ((output (string-trim (buffer-string))))
        (unless (string-empty-p output) output)))))

(defun +omarchy-colors (directory)
  "Return the settings in DIRECTORY's colors.toml as an alist of strings."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "colors.toml" directory))
    (let (colors)
      (while (re-search-forward "^\\([a-z_]+\\) *= *\"\\([^\"]+\\)\"" nil t)
        (push (cons (intern (match-string 1)) (match-string 2)) colors))
      colors)))

;; Some themes, mostly light ones, have colours too faint for text.
(defun +omarchy-readable (color background text)
  "Blend COLOR towards TEXT until its contrast with BACKGROUND is at least 3."
  (let ((luminance
         (lambda (hex)
           (apply #'+ (cl-mapcar
                       (lambda (weight value)
                         (* weight (if (<= value 0.03928)
                                       (/ value 12.92)
                                     (expt (/ (+ value 0.055) 1.055) 2.4))))
                       '(0.2126 0.7152 0.0722)
                       (doom-name-to-rgb hex)))))
        (amount 1.0)
        (result color))
    (while (and (> amount 0)
                (let ((a (funcall luminance result))
                      (b (funcall luminance background)))
                  (< (/ (+ 0.05 (max a b)) (+ 0.05 (min a b))) 3.0)))
      (setq amount (- amount 0.1)
            result (doom-blend color text amount)))
    result))

(let* ((name (or (+omarchy-command "theme" "current")
                 (user-error "Omarchy's current theme is unknown")))
       (colors (+omarchy-colors (or (+omarchy-command "theme" "dir" name)
                                    (user-error "No Omarchy theme %s" name))))
       ;; Doom wants each colour for graphical, 256- and 16-colour frames.
       (get (lambda (key) (when-let* ((color (alist-get key colors)))
                            (list color color color))))
       (o-bg (funcall get 'background))
       (o-fg (funcall get 'foreground))
       ;; The same, for colours used as text.
       (ink (lambda (key)
              (when-let* ((color (alist-get key colors))
                          (color (+omarchy-readable
                                  color (car o-bg) (car o-fg))))
                (list color color color))))
       ;; A shade between background (0) and text (1).
       (shade (lambda (amount) (doom-blend o-fg o-bg amount))))

  (def-doom-theme omarchy
    "The colours of the current Omarchy theme."

    ((bg         o-bg)
     (fg         o-fg)
     (bg-alt     (funcall get 'dark_background))
     (fg-alt     (funcall shade 0.6))

     (base0      (funcall get 'darker_background))
     (base1      (funcall get 'dark_background))
     (base2      (funcall shade 0.05))
     (base3      (funcall shade 0.1))
     (base4      (funcall shade 0.25))
     (base5      (funcall shade 0.5))
     (base6      (funcall shade 0.6))
     (base7      (funcall shade 0.75))
     (base8      (or (funcall get 'bright_foreground) o-fg))
     (grey       base5)

     (red        (funcall ink 'red))
     (yellow     (funcall ink 'yellow))
     ;; Some themes have no orange.
     (orange     (or (funcall ink 'orange) (doom-blend red yellow 0.5)))
     (green      (funcall ink 'green))
     (teal       (funcall ink 'bright_cyan))
     (blue       (funcall ink 'blue))
     (dark-blue  (doom-blend blue bg 0.7))
     (magenta    (funcall ink 'magenta))
     (violet     (funcall ink 'bright_magenta))
     (cyan       (funcall ink 'cyan))
     (dark-cyan  (doom-blend cyan bg 0.7))

     (highlight      (funcall get 'accent))
     (vertical-bar   (funcall shade 0.15))
     (selection      (funcall get 'selection))
     (builtin        magenta)
     (comments       (funcall shade 0.65))
     (doc-comments   (funcall shade 0.75))
     (constants      violet)
     (functions      blue)
     (keywords       red)
     (methods        cyan)
     (operators      orange)
     (type           yellow)
     (strings        green)
     (variables      fg)
     (numbers        magenta)
     (region         (funcall get 'selection))
     (error          red)
     (warning        yellow)
     (success        green)
     (vc-modified    orange)
     (vc-added       green)
     (vc-deleted     red))

    ((mode-line :background base3 :foreground fg)
     (mode-line-inactive :background bg-alt :foreground base5)
     (mode-line-emphasis :foreground highlight))))

;;; omarchy-theme.el ends here
