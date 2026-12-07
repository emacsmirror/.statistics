;; -*- lexical-binding:t; no-byte-compile:t -*-

(require 'org)

(define-advice org-export-new-reference (:override (references &optional datum))
  (if-let* ((ref (org-element-property :raw-value datum)))
      (progn
        (while-let ((_(rassoc ref references))
                    (_(setq datum (org-element-property :parent datum)))
                    (parent-ref (org-element-property :raw-value datum)))
          (setq ref (concat parent-ref "--" ref)))
        (while (rassoc ref references)
          (setq ref (concat ref "I")))
        ref)
    (let ((new (random #x10000000)))
      (while (rassq new references) (setq new (random #x10000000)))
      new)))

(define-advice org-export-format-reference (:override (reference))
  (if (numberp reference)
      (format "org%07x" reference)
    (url-hexify-string reference)))

(define-advice org-export-get-reference (:override (datum info))
  (let ((cache (plist-get info :internal-references)))
    (or (car (rassq datum cache))
        (let* ((crossrefs (plist-get info :crossrefs))
               (cells (org-export-search-cells datum))
               (new (or (cl-some
                         (lambda (cell)
                           (let ((stored (cdr (assoc cell crossrefs))))
                             (when stored
                               (let ((old (org-export-format-reference stored)))
                                 (and (not (assoc old cache)) stored)))))
                         cells)
                        (org-export-new-reference cache datum)))
               (reference-string (org-export-format-reference new)))
          (dolist (cell cells) (push (cons cell new) cache))
          (push (cons reference-string datum) cache)
          (plist-put info :internal-references cache)
          reference-string))))
