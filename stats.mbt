///|
pub(all) struct TagUsage {
  tag : String
  transactions : Int
  postings : Int
} derive(Eq, @debug.Debug)

///|
pub(all) struct JournalStats {
  currencies : Int
  accounts : Int
  transactions : Int
  postings : Int
  assertions : Int
  first_date : Date?
  last_date : Date?
  tags : Array[TagUsage]
} derive(Eq, @debug.Debug)

///|
fn unique_tags(journal : Journal) -> Array[String] {
  let tags : Array[String] = []
  for transaction in journal.transactions {
    for tag in transaction.tags {
      if !tags.any(fn(value) { value == tag }) {
        tags.push(tag)
      }
    }
  }
  tags
}

///|
pub fn Journal::stats(self : Journal) -> JournalStats {
  let mut postings = 0
  for transaction in self.transactions {
    postings = postings + transaction.postings.length()
  }
  let tags : Array[TagUsage] = []
  for tag in unique_tags(self) {
    let mut transaction_count = 0
    let mut posting_count = 0
    for transaction in self.transactions {
      if transaction.tags.any(fn(value) { value == tag }) {
        transaction_count = transaction_count + 1
        posting_count = posting_count + transaction.postings.length()
      }
    }
    tags.push({ tag, transactions: transaction_count, postings: posting_count })
  }
  {
    currencies: self.currencies.length(),
    accounts: self.accounts.length(),
    transactions: self.transactions.length(),
    postings,
    assertions: self.assertions.length(),
    first_date: if self.transactions.is_empty() {
      None
    } else {
      Some(self.transactions[0].date)
    },
    last_date: if self.transactions.is_empty() {
      None
    } else {
      Some(self.transactions[self.transactions.length() - 1].date)
    },
    tags,
  }
}

///|
pub fn JournalStats::to_text(self : JournalStats) -> String {
  let date_range = match (self.first_date, self.last_date) {
    (Some(first), Some(last)) => first.to_iso() + ".." + last.to_iso()
    _ => "none"
  }
  let output = StringBuilder::new()
  output.write_string(
    "STATS currencies=" +
    self.currencies.to_string() +
    " accounts=" +
    self.accounts.to_string() +
    " transactions=" +
    self.transactions.to_string() +
    " postings=" +
    self.postings.to_string() +
    " assertions=" +
    self.assertions.to_string() +
    " dates=" +
    date_range,
  )
  for usage in self.tags {
    output.write_string(
      "\nTAG " +
      usage.tag +
      " transactions=" +
      usage.transactions.to_string() +
      " postings=" +
      usage.postings.to_string(),
    )
  }
  output.to_string()
}
