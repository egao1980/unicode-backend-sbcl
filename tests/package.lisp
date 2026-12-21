(defpackage #:unicode-backend-sbcl/tests
  (:use #:cl #:rove #:unicode-protocol #:unicode-backend-sbcl)
  (:export #:run-conformance))

(in-package #:unicode-backend-sbcl/tests)

(defun %s (&rest cps)
  (map 'string #'code-char cps))

(deftest backend-installed
  ;; 0.3.0: loading registers the backend; the registry picks it when no
  ;; better tier is loaded (cl-stack#932).
  (let ((backend (default-unicode-backend)))
    (ok (typep backend 'sbcl-backend))
    (ok (eq :native (backend-tier backend)) "tier 2: the implementation's tables")
    (ok (null *unicode-backend*) "loading does not set *unicode-backend*")
    (dolist (cap '(:properties :normalize :casefold :script :char-name))
      (ok (member cap (backend-capabilities backend))
          (format nil "capability ~s" cap)))
    (ok (not (member :idna (backend-capabilities backend))))
    (ok (not (member :breaks (backend-capabilities backend))))
    (ok (not (member :uset (backend-capabilities backend))))))

(deftest general-category-ascii
  (ok (eq (general-category #\A) :lu))
  (ok (eq (general-category #\a) :ll))
  (ok (eq (general-category #\1) :nd))
  (ok (eq (general-category #\Space) :zs)))

(deftest binary-predicates
  (ok (alphabetic-p #\A))
  (ok (not (alphabetic-p #\1)))
  (ok (uppercase-p #\A))
  (ok (lowercase-p #\a))
  (ok (digit-p #\7))
  (ok (whitespace-p #\Space))
  (ok (letter-p #\Z))
  (ok (letter-or-digit-p #\9))
  (ok (hex-digit-p #\F)))

(deftest numeric-and-names
  (ok (= (numeric-value #\5) 5))
  (ok (search "LATIN CAPITAL LETTER A" (unicode-name #\A)))
  (ok (= (lookup-name "LATIN CAPITAL LETTER A") #x0041)))

(deftest script-and-block
  (ok (eq (script #\A) :latin))
  (ok (eq (unicode-block #\A) :basic-latin)))

(deftest nfc-nfd
  (let* ((decomp (%s #x65 #x301))
         (comp (string (code-char #x00E9))))
    (ok (string= (normalize decomp :form :nfc) comp))
    (ok (string= (normalize comp :form :nfd) decomp))
    (ok (normalized-p comp :form :nfc))))

(deftest nfkc-ligature
  (ok (string= (normalize (string (code-char #xFB01)) :form :nfkc) "fi")))

(deftest casefold-and-string-case
  (ok (string= (casefold "ß") "ss"))
  (ok (string= (casefold "Straße") "strasse"))
  (ok (string= (downcase "AbC") "abc"))
  (ok (string= (upcase "AbC") "ABC"))
  (ok (string= (titlecase "hello world") "Hello World")))

(deftest titlecase-word-starts
  (ok (string= (titlecase "1st place") "1st Place"))
  (ok (string= (titlecase "123abc def") "123abc Def"))
  (ok (string= (titlecase "21st-century") "21st-Century"))
  (ok (string= (titlecase (%s #x663 #x61 #x62 #x63)) (%s #x663 #x61 #x62 #x63)))
  (ok (string= (titlecase "'quoted' words") "'Quoted' Words")))

(deftest titlecase-final-sigma
  (ok (string= (titlecase "ΟΔΟΣ ΑΣ") "Οδος Ας"))
  (ok (string= (titlecase "ΆΣ ΣΑ") "Άς Σα"))
  (ok (string= (titlecase "Σ") "Σ")))

;;; tests/fixtures/titlecase-icu.sexp and its generator are copied from
;;; egao1980/unicode-backend-cl-unicode 0.1.3 (commit 4d428da), ICU4C 79.
(defun %titlecase-fixture ()
  (with-open-file (in (asdf:system-relative-pathname
                       "unicode-backend-sbcl" "tests/fixtures/titlecase-icu.sexp")
                      :external-format :utf-8)
    (with-standard-io-syntax (read in))))

(deftest titlecase-icu-parity
  (let* ((rows (%titlecase-fixture))
         (misses (remove-if (lambda (row) (string= (titlecase (first row)) (second row)))
                            rows)))
    (ok (= (length rows) 74))
    (ok (null misses)
        (format nil "~d of ~d agree with ICU; misses: ~s"
                (- (length rows) (length misses)) (length rows)
                (mapcar (lambda (row) (list (first row) (titlecase (first row)) (second row)))
                        misses)))))

(deftest mirror-and-age
  (ok (= (mirror-char #\() (char-code #\))))
  (ok (equal (age #\A) '(1 1))))

;;; Binary properties (#8): every property sb-unicode knows; others signal.

(deftest binary-properties-answer
  (ok (xid-start-p #\a))
  (ok (xid-part-p #\1))
  (ok (identifier-start-p #\a))
  (ok (identifier-part-p #\1))
  (ok (not (identifier-start-p #\1)))
  (ok (binary-property-p #xAD :default-ignorable-code-point))
  (ok (binary-property-p #\A :cased))
  (ok (binary-property-p #x200D :join-control))
  (ok (binary-property-p #\Tab :posix-blank))
  (ok (binary-property-p #\( :bidi-mirrored))
  (ok (signals (binary-property-p #\A :nosuch) 'unicode-unsupported)))

(defun %fixture (name)
  (with-open-file (in (asdf:system-relative-pathname
                       "unicode-backend-sbcl" (format nil "tests/fixtures/~a" name))
                      :external-format :utf-8)
    (with-standard-io-syntax
        (let ((*read-eval* nil))
          (read in)))))

(defun %scalar-p (cp)
  (not (<= #xD800 cp #xDFFF)))

(defun %unicode-18-p ()
  "Does this SBCL carry Unicode 18.0 (2.6.11 does, 2.6.7 does not)? The
fixtures are UCD 18.0.0; an older SBCL differs on code points and mappings
added since, so the full sweeps run only on 18.0."
  (eql 18 (sb-unicode:age (code-char #x0558))))

(defmacro if-unicode-18 (&body body)
  `(if (%unicode-18-p)
       (progn ,@body)
       (skip "UCD 18.0.0 sweep: this SBCL carries an older Unicode")))

;;; tests/fixtures/derived-core-ucd.sexp: DerivedCoreProperties.txt 18.0.0,
;;; the Unicode version of SBCL 2.6.11 (generator: gen-derived-core.lisp).
(deftest derived-core-parity
  (if-unicode-18
   (let ((rows (%fixture "derived-core-ucd.sexp")))
     (ok (= (length rows) 7))
     (loop for (property . ranges) in rows
           for expected = (make-array #x110000 :element-type 'bit :initial-element 0)
           do (loop for (from . to) in ranges
                    do (fill expected 1 :start from :end (1+ to)))
              (let ((misses (loop for cp from 0 below #x110000
                                  when (and (%scalar-p cp)
                                            (not (eq (binary-property-p cp property)
                                                     (= 1 (sbit expected cp)))))
                                    collect cp)))
                (ok (null misses)
                    (format nil "~(~a~) vs UCD 18: ~d mismatches, first ~{U+~4,'0X~^ ~}"
                            property (length misses)
                            (subseq misses 0 (min 10 (length misses))))))))))

;;; Simple case mappings (#9) and case folding (#10) against UCD 18.0.0
;;; (tests/fixtures/simple-case-ucd.sexp, generator: gen-simple-case.lisp).

(deftest simple-case-review-rows
  (ok (= (simple-downcase #x130) #x69))
  (ok (= (simple-upcase #x1F80) #x1F88))
  (ok (= (simple-casefold #x1E9E) #xDF))
  (ok (= (simple-casefold #xDF) #xDF) "only a full fold: simple is itself")
  (ok (= (simple-casefold #xFB00) #xFB00) "only a full fold: simple is itself"))

(deftest simple-case-ucd-parity
  (if-unicode-18
   (let ((table (make-hash-table)))
     (dolist (row (%fixture "simple-case-ucd.sexp"))
       (setf (gethash (first row) table) (rest row)))
     (loop for (name function index)
             in (list (list "simple-upcase" #'simple-upcase 0)
                      (list "simple-downcase" #'simple-downcase 1)
                      (list "simple-titlecase" #'simple-titlecase 2)
                      (list "simple-casefold" #'simple-casefold 3))
           do (let ((misses (loop for cp from 0 below #x110000
                                  for row = (gethash cp table)
                                  when (and (%scalar-p cp)
                                            (/= (funcall function cp)
                                                (if row (nth index row) cp)))
                                    collect cp)))
                (ok (null misses)
                    (format nil "~a vs UCD 18: ~d mismatches, first ~{U+~4,'0X~^ ~}"
                            name (length misses)
                            (subseq misses 0 (min 10 (length misses))))))))))

(deftest casefold-ucd-parity
  (if-unicode-18
   (let ((table (make-hash-table)))
     (dolist (row (%fixture "simple-case-ucd.sexp"))
       (setf (gethash (first row) table) (sixth row)))
     (let ((misses (loop for cp from 0 below #x110000
                         when (and (%scalar-p cp)
                                   (string/= (casefold (string (code-char cp)))
                                             (map 'string #'code-char
                                                  (or (gethash cp table) (list cp)))))
                           collect cp)))
       (ok (null misses)
           (format nil "casefold vs UCD 18: ~d mismatches, first ~{U+~4,'0X~^ ~}"
                   (length misses) (subseq misses 0 (min 10 (length misses)))))))))

(deftest casefold-cherokee
  (ok (string= (casefold (%s #x13A0)) (casefold (%s #xAB70))))
  (ok (string= (casefold (%s #x13A0 #xAB70 #x13F0 #x13F8)) (%s #x13A0 #x13A0 #x13F0 #x13F0)))
  (ok (string= (casefold "aᎠꭰb") (%s #x61 #x13A0 #x13A0 #x62))))

(deftest casefold-idempotent
  (let ((misses (loop for cp from 0 below #x110000
                      for s = (and (%scalar-p cp)
                                   (not (eq :cn (general-category cp)))
                                   (casefold (string (code-char cp))))
                      when (and s (string/= s (casefold s)))
                        collect cp)))
    (ok (null misses)
        (format nil "~d code points fold twice differently, first ~{U+~4,'0X~^ ~}"
                (length misses) (subseq misses 0 (min 10 (length misses)))))))
