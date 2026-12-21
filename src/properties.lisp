(in-package #:unicode-backend-sbcl)

#+sbcl
(progn
  (defparameter *proplist-properties*
    (remove-if-not
     (lambda (key)
       ;; The list grows with SBCL: 2.6.7 has PropList.txt and emoji-data.txt,
       ;; 2.6.11 also DerivedCoreProperties.txt. Keep what this SBCL answers.
       (handler-case (progn (sb-unicode:proplist-p #\a key) t)
         (error () nil)))
     '(:white-space :bidi-control :join-control :dash :hyphen :quotation-mark
       :terminal-punctuation :other-math :hex-digit :ascii-hex-digit
       :other-alphabetic :ideographic :diacritic :extender :other-lowercase
       :other-uppercase :noncharacter-code-point :other-grapheme-extend
       :ids-binary-operator :ids-trinary-operator :ids-unary-operator :radical
       :unified-ideograph :other-default-ignorable-code-point :deprecated
       :soft-dotted :logical-order-exception :other-id-start :other-id-continue
       :id-compat-math-continue :id-compat-math-start :sentence-terminal
       :variation-selector :pattern-white-space :pattern-syntax
       :prepended-concatenation-mark :regional-indicator :modifier-combining-mark
       :changes-when-lowercased :changes-when-uppercased :changes-when-titlecased
       :changes-when-casefolded :changes-when-casemapped :grapheme-extend
       :grapheme-base :grapheme-link :emoji :emoji-presentation :emoji-modifier
       :emoji-modifier-base :emoji-component :extended-pictographic))
    "Binary properties this SBCL's sb-unicode:proplist-p answers, as protocol
keywords. Probed at load time.")
  (defun %proplist-key (property)
    "PROPERTY when sb-unicode:proplist-p answers it, else NIL."
    (and (member property *proplist-properties* :test #'eq) property))
  (defun %default-ignorable-p (ch)
    "Default_Ignorable_Code_Point as DerivedCoreProperties.txt defines it:
Other_Default_Ignorable_Code_Point, Cf or Variation_Selector, minus White_Space,
U+FFF9–FFFB, U+13430–1343F and Prepended_Concatenation_Mark.
sb-unicode:default-ignorable-p (2.6.11) still has an old fixed list for the
last two and answers T for 21 code points (U+0605, U+0890, U+13430, ...)."
    (let ((c (char-code ch)))
      (and (or (sb-unicode:proplist-p ch :other-default-ignorable-code-point)
               (eq (sb-unicode:general-category ch) :cf)
               (sb-unicode:proplist-p ch :variation-selector))
           (not (or (sb-unicode:proplist-p ch :white-space)
                    (<= #xFFF9 c #xFFFB)
                    (<= #x13430 c #x1343F)
                    (sb-unicode:proplist-p ch :prepended-concatenation-mark))))))
  (defun %id-start-p (ch)
    "ID_Start (UAX #31): L, Nl or Other_ID_Start, minus Pattern_Syntax and
Pattern_White_Space. Derived, so it holds on SBCL versions whose proplist-p
lacks DerivedCoreProperties."
    (and (or (member (sb-unicode:general-category ch) '(:lu :ll :lt :lm :lo :nl))
             (sb-unicode:proplist-p ch :other-id-start))
         (not (sb-unicode:proplist-p ch :pattern-syntax))
         (not (sb-unicode:proplist-p ch :pattern-white-space))))
  (defun %id-continue-p (ch)
    "ID_Continue (UAX #31): ID_Start, Mn, Mc, Nd, Pc or Other_ID_Continue, minus
Pattern_Syntax and Pattern_White_Space."
    (or (%id-start-p ch)
        (and (or (member (sb-unicode:general-category ch) '(:mn :mc :nd :pc))
                 (sb-unicode:proplist-p ch :other-id-continue))
             (not (sb-unicode:proplist-p ch :pattern-syntax))
             (not (sb-unicode:proplist-p ch :pattern-white-space)))))
  (defparameter *not-xid-continue*
    '(#x037A #x309B #x309C #xFC5E #xFC5F #xFC60 #xFC61 #xFC62 #xFC63 #xFDFA #xFDFB
      #xFE70 #xFE72 #xFE74 #xFE76 #xFE78 #xFE7A #xFE7C #xFE7E)
    "ID_Continue code points that are not XID_Continue: NFKC would take an
identifier out of the class (DerivedCoreProperties.txt, XID_Continue).")
  (defparameter *not-xid-start*
    (append '(#x0E33 #x0EB3 #xFF9E #xFF9F) *not-xid-continue*)
    "ID_Start code points that are not XID_Start (DerivedCoreProperties.txt, XID_Start).")

  (defmethod backend-binary-property-p ((backend sbcl-backend) code-point property)
    "Any binary property of *PROPLIST-PROPERTIES*, the derived ones below,
:BIDI-MIRRORED and :POSIX-BLANK. Any other PROPERTY signals UNICODE-UNSUPPORTED."
    (declare (ignore backend))
    (let ((ch (%char code-point)))
      (case property
        (:alphabetic (%truth (sb-unicode:alphabetic-p ch)))
        (:lowercase (%truth (sb-unicode:lowercase-p ch)))
        (:uppercase (%truth (sb-unicode:uppercase-p ch)))
        (:cased (%truth (sb-unicode:cased-p ch)))
        (:case-ignorable (%truth (sb-unicode:case-ignorable-p ch)))
        (:default-ignorable-code-point (%truth (%default-ignorable-p ch)))
        (:math (%truth (sb-unicode:math-p ch)))
        (:id-start (%truth (%id-start-p ch)))
        (:id-continue (%truth (%id-continue-p ch)))
        (:xid-start (and (not (member code-point *not-xid-start*)) (%truth (%id-start-p ch))))
        (:xid-continue (and (not (member code-point *not-xid-continue*)) (%truth (%id-continue-p ch))))
        (:bidi-mirrored (%truth (sb-unicode:mirrored-p ch)))
        (:posix-blank
         (or (char= ch #\Tab)
             (eq (sb-unicode:general-category ch) :zs)))
        (otherwise
         (let ((key (%proplist-key property)))
           (unless key
             (error 'unicode-unsupported
                    :code-point code-point
                    :capability :properties
                    :message (format nil "unicode-backend-sbcl has no binary property ~s on this SBCL"
                                     property)))
           (%truth (sb-unicode:proplist-p ch key)))))))

  (defmethod backend-int-property ((backend sbcl-backend) code-point property)
    (declare (ignore backend))
    (let ((ch (%char code-point)))
      (case property
        (:general-category (sb-unicode:general-category ch))
        (:bidi-class (sb-unicode:bidi-class ch))
        (:canonical-combining-class (sb-unicode:combining-class ch))
        (:block (sb-unicode:char-block ch))
        (:script (sb-unicode:script ch))
        (:east-asian-width (sb-unicode:east-asian-width ch))
        (:word-break (sb-unicode:word-break-class ch))
        (otherwise
         (error 'unicode-unsupported
                :code-point code-point
                :capability :properties
                :message (format nil "unicode-backend-sbcl has no int property ~s"
                                 property))))))

  (defmethod backend-script-extensions ((backend sbcl-backend) code-point)
    ;; sb-unicode has Script only, not Script_Extensions.
    (list (backend-int-property backend code-point :script)))

  (defmethod backend-char-name ((backend sbcl-backend) code-point &key (choice :unicode))
    (declare (ignore backend))
    (let ((ch (%char code-point)))
      (ecase choice
        (:unicode
         (let ((n (char-name ch)))
           (when n (%name-spaces n))))
        (:alias nil)
        (:extended
         (or (let ((n (char-name ch)))
               (when n (%name-spaces n)))
             (sb-unicode:unicode-1-name ch))))))

  (defmethod backend-lookup-name ((backend sbcl-backend) name)
    (declare (ignore backend))
    (let ((ch (or (name-char (%name-underscores name))
                  (name-char name))))
      (when ch (char-code ch))))

  (defmethod backend-numeric-value ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (sb-unicode:numeric-value (%char code-point)))

  (defmethod backend-digit-value ((backend sbcl-backend) code-point &key (radix 10))
    (declare (ignore backend))
    (let* ((ch (%char code-point))
           (v (or (sb-unicode:digit-value ch)
                  (digit-char-p ch radix))))
      (when (and (integerp v) (< v radix))
        v)))

  (defmethod backend-mirror-char ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (let ((m (sb-unicode:bidi-mirroring-glyph (%char code-point))))
      (if m (char-code m) code-point)))

  (defmethod backend-age ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (multiple-value-bind (major minor) (sb-unicode:age (%char code-point))
      (when major
        (list major (or minor 0)))))

  (defmethod backend-property-value-name ((backend sbcl-backend) property value &key short)
    (declare (ignore backend property short))
    (if (keywordp value)
        (string-downcase (symbol-name value))
        (princ-to-string value)))
) ; progn
