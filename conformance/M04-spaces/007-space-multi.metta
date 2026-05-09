; M04 spaces: multiple atoms in space
!(add-atom &space (a 1))
!(add-atom &space (a 2))
!(collapse-bind (match &space (a $x) $x))
