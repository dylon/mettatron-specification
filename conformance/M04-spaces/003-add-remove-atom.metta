; M04 spaces: explicit add-atom and remove-atom
!(add-atom &self (foo 1))
!(add-atom &self (foo 2))
!(get-atoms &self)
!(remove-atom &self (foo 1))
!(get-atoms &self)
