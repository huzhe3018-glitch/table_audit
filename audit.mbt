///|
/// Locations are one-based. InvalidMask refers to an original row.
/// Other positions refer to exported cells. Counts are expected, actual.
/// InvalidMask(0) means an inconsistent count of input rows.
#derive(Eq, Debug)
pub(all) enum Finding {
  Clean
  InvalidMask(Int32)
  RowCount(Int32, Int32)
  ColumnCount(Int32, Int32, Int32)
  ChangedText(Int32, Int32)
}

///|
/// Verify retained cells after accepting tracked deletions in a simple table.
/// The two exclusion masks refer to positions *before* accepting revisions.
/// Do not emit the actual text, which may have been deliberately removed.
pub fn audit(
  original : Array[Array[String]],
  skip_rows : Array[Bool],
  skip_cells : Array[Array[Bool]],
  output : Array[Array[String]],
) -> Finding {
  let keep = match retained_rows(original, skip_rows, skip_cells) {
    Err(index) => return InvalidMask(index)
    Ok(n) => n
  }
  let rows = original.length()
  if keep != output.length() {
    return RowCount(keep, output.length())
  }
  let mut ri = 0
  for i in 0..<rows {
    if skip_rows[i] {
      continue
    }
    let row = original[i]
    let flags = skip_cells[i]
    let after = output[ri]
    let mut width = 0
    for exclude in flags {
      if !exclude {
        width += 1
      }
    }
    if width != after.length() {
      return ColumnCount(ri + 1, width, after.length())
    }
    let mut ci = 0
    for j in 0..<row.length() {
      if !flags[j] {
        if row[j] != after[ci] {
          return ChangedText(ri + 1, ci + 1)
        }
        ci += 1
      }
    }
    ri += 1
  }
  Clean
}

///|
/// Check every mask row, including skipped ones, before reading the export.
fn retained_rows(
  original : Array[Array[String]],
  skip_rows : Array[Bool],
  skip_cells : Array[Array[Bool]],
) -> Result[Int32, Int32] {
  let rows = original.length()
  if rows != skip_rows.length() || rows != skip_cells.length() {
    return Err(0)
  }
  let mut keep = 0
  for i in 0..<rows {
    if original[i].length() != skip_cells[i].length() {
      return Err(i + 1)
    }
    if !skip_rows[i] {
      keep += 1
    }
  }
  Ok(keep)
}

///|
/// Make an independent expected table. A retained row can have zero cells.
/// Errors are InvalidMask with the same meaning as in audit.
pub fn project(
  original : Array[Array[String]],
  skip_rows : Array[Bool],
  skip_cells : Array[Array[Bool]],
) -> Result[Array[Array[String]], Finding] {
  if retained_rows(original, skip_rows, skip_cells) is Err(index) {
    return Err(InvalidMask(index))
  }
  let out = []
  for i in 0..<original.length() {
    if !skip_rows[i] {
      let cells = []
      for j in 0..<original[i].length() {
        if !skip_cells[i][j] {
          cells.push(original[i][j])
        }
      }
      out.push(cells)
    }
  }
  Ok(out)
}
