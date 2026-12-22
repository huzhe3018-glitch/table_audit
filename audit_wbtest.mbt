///|
test "report retained wrong value even when column count agrees" {
  let order = [["门框", "80", "60"]]
  let deleted = [[false, true, false]]
  assert_true(
    audit(order, [false], deleted, [["门框", "80"]]) == ChangedText(1, 2),
  )
}

///|
test "mismatched row mask" {
  assert_true(audit([["A"]], [], [[false]], []) == InvalidMask(0))
}

///|
test "mismatched cell mask" {
  assert_true(audit([["A"]], [false], [[]], [["A"]]) == InvalidMask(1))
}

///|
test "extra row" {
  assert_true(audit([["A"]], [true], [[false]], [["A"]]) == RowCount(0, 1))
}

///|
test "repeated text in separate cells" {
  assert_true(
    audit([["60", "60"]], [false], [[true, false]], [["60"]]) == Clean,
  )
}

///|
test "empty input" {
  assert_true(audit([], [], [], []) == Clean)
}

///|
test "empty string is still a cell" {
  assert_true(audit([[""]], [false], [[false]], [[]]) == ColumnCount(1, 1, 0))
}

///|
test "a retained row with no cells is still a row" {
  let original = [["drop"], [], ["a", "b"]]
  let rows = [false, false, false]
  let flags = [[true], [], [true, false]]
  assert_true(project(original, rows, flags) == Ok([[], [], ["b"]]))
  assert_true(audit(original, rows, flags, [[], [], ["b"]]) == Clean)
  assert_true(audit(original, rows, flags, [[], ["b"]]) == RowCount(3, 2))
}

///|
test "validate deleted rows as well, before comparing output" {
  let original = [["x"], ["x"]]
  assert_true(
    project(original, [false, true], [[false], []]) == Err(InvalidMask(2)),
  )
  assert_true(
    audit(original, [false, true], [[false], []], []) == InvalidMask(2),
  )
  assert_true(project(original, [false, true], []) == Err(InvalidMask(0)))
}

///|
test "multiple skipped cells and rows shift exported coordinates" {
  let original = [["a"], ["b"], ["c"], ["d", "e", "f", "g"]]
  let rows = [true, false, true, false]
  let flags = [[false], [false], [true], [true, false, true, false]]
  assert_true(project(original, rows, flags) == Ok([["b"], ["e", "g"]]))
  assert_true(
    audit(original, rows, flags, [["b"], ["e", "d"]]) == ChangedText(2, 2),
  )
  assert_true(
    audit(original, rows, flags, [["b"], ["e"]]) == ColumnCount(2, 2, 1),
  )
}

///|
test "projected rows do not alias original rows" {
  let src = [["A"]]
  match project(src, [false], [[false]]) {
    Ok(target) => {
      target[0][0] = "B"
      assert_true(src == [["A"]])
    }
    Err(_) => fail("valid mask rejected")
  }
}

///|
test "do not trim, round, or ignore ordering" {
  let flags = [[false, false]]
  for row in [["60 ", "甲"], ["060", "甲"], ["甲", "60"]] {
    assert_true(
      audit([["60", "甲"]], [false], flags, [row]) == ChangedText(1, 1),
    )
  }
}

///|
test "exhaust 144 single row and column deletion combinations" {
  let mut count = 0
  let mut wrong_width = 0
  for height in 2..<=4 {
    for width in 2..<=4 {
      for drop_row in -1..<height {
        for drop_col in -1..<width {
          let original = Array::makei(height, r => {
            Array::makei(width, c => "r\{r}c\{c}")
          })
          let rows = Array::makei(height, r => r == drop_row)
          let flags = Array::makei(height, _ => {
            Array::makei(width, c => c == drop_col)
          })
          // Compute reference positions from output indices, independently of both masks.
          let h = if drop_row < 0 { height } else { height - 1 }
          let w = if drop_col < 0 { width } else { width - 1 }
          let undeleted = Array::makei(h, r => {
            original[if drop_row >= 0 && r >= drop_row { r + 1 } else { r }]
          })
          let expected = Array::makei(h, r => {
            Array::makei(w, c => {
              undeleted[r][if drop_col >= 0 && c >= drop_col {
                c + 1
              } else {
                c
              }]
            })
          })
          assert_true(project(original, rows, flags) == Ok(expected))
          assert_true(audit(original, rows, flags, expected) == Clean)
          if drop_col >= 0 {
            assert_true(
              audit(original, rows, flags, undeleted) ==
              ColumnCount(1, w, width),
            )
            wrong_width += 1
          }
          expected[h - 1][w - 1] = "changed"
          assert_true(
            audit(original, rows, flags, expected) == ChangedText(h, w),
          )
          count += 1
        }
      }
    }
  }
  assert_true(count == 144 && wrong_width == 108)
}
