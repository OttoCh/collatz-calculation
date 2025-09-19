import argv
import gleam/int
import gleam/io
import gleam/result

// Lets create a pipeline of data processing.
// I give a number
// Then it do that collatz conjectur
// when even do 3x + 1
// when odd divide by 2
// repeat until it == 1

pub fn main() -> Nil {
  case argv.load().arguments {
    [n] -> {
      collatz_calculation(int.base_parse(n, 10) |> result.unwrap(0))
      Nil
    }
    _ -> io.println("Usage: vars get <name>")
  }
}

pub fn collatz_calculation(n: Int) -> Int {
  io.println("n=" <> int.to_string(n))
  case n {
    1 -> 1
    _ -> {
      case n % 2 {
        0 -> collatz_calculation(n / 2)
        _ -> collatz_calculation(3 * n + 1)
      }
    }
  }
}
// fn get(name: String) -> Nil {
//   let value = envoy.get(name) |> result.unwrap("")
//   io.println(format_pair(name, value))
// }

// fn format_pair(name: String, value: String) -> String {
//   name <> "=" <> value
// }
