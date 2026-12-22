///|
test "incorrect format and missing fields reveal no values" {
  for
    input in [
      "", "{}", "{\"original\":\"sensitive\"}", "{\"original\":[],\"original\":[],\"skip_rows\":[],\"skip_cells\":[],\"output\":[]}",
      "{\"original\":[[1]],\"skip_rows\":[false],\"skip_cells\":[[false]],\"output\":[[\"1\"]]}",
    ] {
    assert_true(check_json(input) == "{\"kind\":\"InvalidInput\"}")
  }
}

///|
test "return only the coordinates of the misplaced value" {
  let data =
    #|{"original":[["框","old","new"]],"skip_rows":[false],"skip_cells":[[false,true,false]],"output":[["框","old"]]}
  let actual = @json.parse(check_json(data))
  assert_true(actual == { "kind": "ChangedText", "row": 1, "column": 2 })
}

///|
test "report counts and invalid masks" {
  let req = "{\"original\":[[\"x\"]],\"skip_rows\":[false],"
  let good = req + "\"skip_cells\":[[false]],\"output\":"
  assert_true(
    @json.parse(check_json(good + "[[\"x\"]]}")) == { "kind": "Clean" },
  )
  assert_true(
    @json.parse(check_json(good + "[]}")) ==
    { "kind": "RowCount", "expected": 1, "actual": 0 },
  )
  assert_true(
    @json.parse(check_json(good + "[[]]}")) ==
    { "kind": "ColumnCount", "row": 1, "expected": 1, "actual": 0 },
  )
  assert_true(
    @json.parse(check_json(req + "\"skip_cells\":[[]],\"output\":[]}")) ==
    { "kind": "InvalidMask", "row": 1 },
  )
}
