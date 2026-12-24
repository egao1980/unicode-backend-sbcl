(defsystem "unicode-backend-sbcl"
  :version "0.3.1"
  :description "unicode-protocol backend over SBCL sb-unicode (no IDNA/breaks/uset)"
  :author "Nikolai Matiushev"
  :license "MIT"
  :depends-on ((:version "unicode-protocol" "0.2.0"))

  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "util")
               (:file "backend")
               (:file "properties")
               (:file "normalize")
               (:file "case"))
  :in-order-to ((test-op (test-op "unicode-backend-sbcl/tests"))))

(defsystem "unicode-backend-sbcl/tests"
  :depends-on ("unicode-backend-sbcl" "unicode-protocol/conformance" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "conformance")
               (:file "backend-test")
               (:static-file "fixtures/titlecase-icu.sexp")
               (:static-file "fixtures/simple-case-ucd.sexp")
               (:static-file "fixtures/derived-core-ucd.sexp"))
  :perform (test-op (o c)
                    (unless (symbol-call :unicode-backend-sbcl/tests :run-conformance)
                      (error "unicode-protocol/conformance failed for unicode-backend-sbcl"))
                    (unless (symbol-call :rove :run c)
                      (error "tests failed for ~A" (component-name c)))))
