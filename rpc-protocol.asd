(defsystem "rpc-protocol"
  :version "0.4.0"
  :description "CLOS RPC protocol for cl-stack (interaction modes + codec GFs; encoding-agnostic)"
  :author "Nikolai Matiushev"
  :license "MIT"
  :serial t
  :pathname "src"
  :components ((:file "package")
               (:file "conditions")
               (:file "protocol"))
  :in-order-to ((test-op (test-op "rpc-protocol/tests"))))

(defsystem "rpc-protocol/tests"
  :depends-on ("rpc-protocol" (:version "rove" "0.15.1") (:version "rove-fixtures" "0.1.2"))
  :properties (:cl-repo (:ci (:with ("dissect"))))
  :pathname "tests"
  :serial t
  :components ((:file "package")
               (:file "protocol-test"))
  :perform (test-op (o c)
             (unless (symbol-call :rove :run c)
               (error "tests failed for ~A" (component-name c)))))
