///|
fn main {
  let items = [
    ["品名", "原数量", "确认数量"],
    ["门框", "80 套", "60 套"],
  ]
  let rows = [false, false]
  let cells = [[false, true, false], [false, true, false]]
  let ok = [["品名", "确认数量"], ["门框", "60 套"]]
  let bad = [["品名", "确认数量"], ["门框", "80 套"]]
  debug(@audit.audit(items, rows, cells, items))
  debug(@audit.audit(items, rows, cells, bad))
  debug(@audit.audit(items, rows, cells, ok))
}
