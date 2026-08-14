///|
pub(all) struct HierarchyRow {
  path : String
  depth : Int
  currency : String
  direct_balance : Int64
  rolled_balance : Int64
  declared : Bool
} derive(Eq, @debug.Debug)

///|
pub(all) struct HierarchyReport {
  date : Date
  rows : Array[HierarchyRow]
} derive(Eq, @debug.Debug)

///|
fn account_prefixes(name : String) -> Array[String] {
  let values : Array[String] = []
  for index, char in name {
    if char == ':' {
      values.push(name[:index].to_owned())
    }
  }
  values.push(name)
  values
}

///|
fn hierarchy_depth(path : String) -> Int {
  let mut result = 0
  for char in path {
    if char == ':' {
      result = result + 1
    }
  }
  result
}

///|
fn hierarchy_row_index(
  rows : Array[HierarchyRow],
  path : String,
  currency : String,
) -> Int? {
  for index, row in rows {
    if row.path == path && row.currency == currency {
      return Some(index)
    }
  }
  None
}

///|
fn ensure_hierarchy_row(
  rows : Array[HierarchyRow],
  path : String,
  currency : String,
  declared : Bool,
) -> Int {
  match hierarchy_row_index(rows, path, currency) {
    Some(index) => {
      if declared && !rows[index].declared {
        let row = rows[index]
        rows[index] = { ..row, declared: true }
      }
      index
    }
    None => {
      rows.push({
        path,
        depth: hierarchy_depth(path),
        currency,
        direct_balance: 0L,
        rolled_balance: 0L,
        declared,
      })
      rows.length() - 1
    }
  }
}

///|
fn add_hierarchy_balance(
  rows : Array[HierarchyRow],
  index : Int,
  direct : Int64,
  rolled : Int64,
) -> Result[Unit, Diagnostic] {
  let row = rows[index]
  let new_direct = match
    add_minor_checked(
      row.direct_balance,
      direct,
      "hierarchy.direct[" + row.path + "]",
    ) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  let new_rolled = match
    add_minor_checked(
      row.rolled_balance,
      rolled,
      "hierarchy.rolled[" + row.path + "]",
    ) {
    Ok(value) => value
    Err(error) => return Err(error)
  }
  rows[index] = {
    ..row,
    direct_balance: new_direct,
    rolled_balance: new_rolled,
  }
  Ok(())
}

///|
/// Roll every account balance into all colon-separated parent paths.
pub fn Journal::hierarchy_report(
  self : Journal,
  date : Date,
) -> Result[HierarchyReport, Diagnostic] {
  let rows : Array[HierarchyRow] = []
  for account in self.accounts {
    let balance = match self.balance_at(account.name, date) {
      Ok(value) => value.minor
      Err(error) => return Err(error)
    }
    let prefixes = account_prefixes(account.name)
    for index, prefix in prefixes {
      let declared = prefix == account.name
      let row_index = ensure_hierarchy_row(
        rows,
        prefix,
        account.currency,
        declared,
      )
      match
        add_hierarchy_balance(
          rows,
          row_index,
          if index == prefixes.length() - 1 {
            balance
          } else {
            0L
          },
          balance,
        ) {
        Ok(_) => ()
        Err(error) => return Err(error)
      }
    }
  }
  Ok({ date, rows })
}

///|
pub fn HierarchyReport::to_text(
  self : HierarchyReport,
  journal : Journal,
) -> String {
  let output = StringBuilder::new()
  output.write_string("HIERARCHY date=" + self.date.to_iso())
  for row in self.rows {
    let currency = journal.currency(row.currency).unwrap()
    let mut indent = ""
    for index = 0; index < row.depth; index = index + 1 {
      indent = indent + "  "
    }
    output.write_string(
      "\n" +
      indent +
      row.path +
      " rolled=" +
      Amount::from_minor(row.rolled_balance, row.currency).format(currency) +
      " direct=" +
      Amount::from_minor(row.direct_balance, row.currency).format(currency) +
      " " +
      row.currency +
      " declared=" +
      row.declared.to_string(),
    )
  }
  output.to_string()
}
