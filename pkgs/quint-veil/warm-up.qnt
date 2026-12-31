// What the build of quint-veil checks once with each part of Veil: its model checker and its SMT solver.
module warmUp {
  var n: int

  action init = n' = 0
  action step = n' = (n + 1) % 5

  val belowFive = 0 <= n and n < 5
}
