;;; Generator for derived-core-ucd.sexp: binary properties from
;;; https://www.unicode.org/Public/18.0.0/ucd/DerivedCoreProperties.txt
;;; (the Unicode version SBCL 2.6.11 carries). Not part of any system.
;;;
;;;   (load "tests/fixtures/gen-derived-core.lisp")
;;;   (gen-derived-core:write-fixture #p".../DerivedCoreProperties.txt"
;;;                                   #p".../tests/fixtures/derived-core-ucd.sexp")

(defpackage #:gen-derived-core
  (:use #:cl)
  (:export #:*properties* #:write-fixture))

(in-package #:gen-derived-core)

(defparameter *properties*
  '((:id-start "ID_Start")
    (:id-continue "ID_Continue")
    (:xid-start "XID_Start")
    (:xid-continue "XID_Continue")
    (:default-ignorable-code-point "Default_Ignorable_Code_Point")
    (:cased "Cased")
    (:case-ignorable "Case_Ignorable"))
  "Protocol keyword, DerivedCoreProperties.txt name.")

(defun ranges (path name)
  "((from . to) ...) listed for NAME in PATH, in file order."
  (with-open-file (in path :external-format :utf-8)
    (loop for line = (read-line in nil)
          while line
          for body = (string-trim " " (subseq line 0 (or (position #\# line) (length line))))
          for semi = (position #\; body)
          when (and semi (string= name (string-trim " " (subseq body (1+ semi)))))
            collect (let* ((code (string-trim " " (subseq body 0 semi)))
                           (dots (search ".." code)))
                      (if dots
                          (cons (parse-integer code :end dots :radix 16)
                                (parse-integer code :start (+ dots 2) :radix 16))
                          (let ((cp (parse-integer code :radix 16)))
                            (cons cp cp)))))))

(defun write-fixture (derived-core path)
  (with-open-file (out path :direction :output :if-exists :supersede
                            :external-format :utf-8)
    (with-standard-io-syntax
      (let ((*print-base* 16) (*print-radix* t))
        (format out ";;; DerivedCoreProperties.txt 18.0.0. Generator: gen-derived-core.lisp.~%~
             ;;; Rows: (property (from . to) ...).~%(~%")
        (loop for (property name) in *properties*
              do (format out " (~s~{ ~s~})~%" property (ranges derived-core name)))
        (format out ")~%"))))
  path)
