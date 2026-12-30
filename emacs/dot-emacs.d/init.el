;;; init.el --- Bootstrap loader for ~/gh/y4suyuki/myemacs -*- lexical-binding: t; -*-

;; Keep Emacs's auto-generated custom settings out of read-only Nix init.el.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))

;; Configure package archives so `:ensure t` packages in myemacs resolve cleanly.
(require 'package)
(setq package-archives
      '(("gnu" . "https://elpa.gnu.org/packages/")
        ("nongnu" . "https://elpa.nongnu.org/nongnu/")
        ("melpa" . "https://melpa.org/packages/")))
(package-initialize)
(unless (file-exists-p
         (expand-file-name "elpa/archives/melpa/archive-contents" user-emacs-directory))
  (package-refresh-contents))

;; Load main configuration from the myemacs repo.
(let ((myemacs-init (expand-file-name "~/gh/y4suyuki/myemacs/init.el")))
  (if (file-exists-p myemacs-init)
      (progn
        (load myemacs-init)
        ;; Filter out missing org-agenda-files (e.g. unmounted ~/s3-fs/org) so
        ;; headless emacs --daemon never hangs on an interactive prompt.
        (when (boundp 'org-agenda-files)
          (setq org-agenda-files (seq-filter #'file-exists-p org-agenda-files))))
    (message "myemacs init.el not found at %s" myemacs-init)))

;; Load custom.el after package-initialize so saved MELPA themes are on load-path.
(when (file-exists-p custom-file)
  (load custom-file))
