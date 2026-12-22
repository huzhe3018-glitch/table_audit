///|
#derive(@json.FromJson)
priv struct Request {
  original : Array[Array[String]]
  skip_rows : Array[Bool]
  skip_cells : Array[Array[Bool]]
  output : Array[Array[String]]
}

///|
/// Validate one JSON request. No input or decoder error text is returned.
#export_name("check_json")
pub fn check_json(input : String) -> String {
  let req : Request = @json.from_json(
    @json.parse(input, reject_duplicate_keys=true),
  ) catch {
    _ => return "{\"kind\":\"InvalidInput\"}"
  }
  let result : Json = match
    @table.audit(req.original, req.skip_rows, req.skip_cells, req.output) {
    Clean => { "kind": "Clean" }
    InvalidMask(row) => { "kind": "InvalidMask", "row": row }
    RowCount(want, got) =>
      { "kind": "RowCount", "expected": want, "actual": got }
    ColumnCount(row, want, got) =>
      { "kind": "ColumnCount", "row": row, "expected": want, "actual": got }
    ChangedText(row, col) =>
      { "kind": "ChangedText", "row": row, "column": col }
  }
  result.stringify()
}
