import argv
import gleam/erlang/process.{type Subject}
import gleam/int
import gleam/io
import gleam/otp/actor
import gleam/result

// Lets create a pipeline of data processing.
// I give a number
// Then it do that collatz conjectur
// when even do 3x + 1
// when odd divide by 2
// repeat until it == 1

pub fn main() -> Nil {
  // Lets try to 5 thread to tackle any 0..n calculation and see if it all return to 1, returning its calculation as array
  // Sample Collatz calculation here
  // case argv.load().arguments {
  //   [n] -> {

  // Create 1 actor for each iteration
  // let initial_n =
  //   int.base_parse(n, 10)
  //   |> result.unwrap(1)

  // Buat actor baru dengan suatu kondisi awal, dan dia harus panggil fungsi apa jika ada yang memberikan dia perintah
  let assert Ok(actor) =
    #(0, [])
    |> actor.new()
    |> actor.on_message(handle_collatz)
    |> actor.start
  let subject = actor.data

  // Kirim perintah agar Actor yang kita tuju ini memulai Calculate dengna argument 3
  process.send(subject, Calculate(3))
  // ini Synchronized call, Meminta agar Actor yang kita tuju memberikan response dalam waktu 10ms
  let assert Ok(#(1, arr)) = process.call(subject, 10, GetResult)
  echo arr

  process.send(subject, Calculate(4))
  let assert Ok(#(1, arr)) = process.call(subject, 10, GetResult)

  echo arr
  Nil
  //   }
  //   _ -> io.println("Usage: vars get <name>")
  // }
}

pub fn collatz_calculation(n: Int) -> Int {
  // io.println("n=" <> int.to_string(n))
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

pub fn collatz_calculation2(state: #(Int, List(Int))) -> #(Int, List(Int)) {
  // io.println("n=" <> int.to_string(n))
  let #(n, current_all_n) = state
  let current_all_n = [n, ..current_all_n]
  case n {
    1 -> #(1, current_all_n)
    _ -> {
      case n % 2 {
        0 -> collatz_calculation2(#(n / 2, current_all_n))
        _ -> collatz_calculation2(#(3 * n + 1, current_all_n))
      }
    }
  }
}

pub type CollatzThread {
  // Tipe tipe command yang bisa dipanggil oleh Actor, jangan taruh bahasa bisnis disini
  // Gunakan ini hanya untuk trigger agar actor berjalan dan agar actor memberikan hasil yang sekarang dia pegang
  // kita bisa menggunakan generic type disini dengan CollatzThread(element), tetapi kalau tidak ada keperluan jangan
  Calculate(Int)
  GetResult(result: Subject(Result(#(Int, List(Int)), Nil)))
  Shutdown
}

fn handle_collatz(
  // Dalam fungsi ini, hanya boleh ada satu state saja, artinya kita perlu buat tuple atau buat type jika data yang kita pakai complex
  // Apa yang kita declare sebagai argument disini akan jadi semacam global variable bagi 1 actor itu
  state: #(Int, List(Int)),
  // Ini adalah tipe tipe "command" yang bisa dipanggil oleh actornya, 
  collatz_thread: CollatzThread,
  // actor.Next ini hanya memberi tau, apa yang mesti dilakukan oleh actor ini jika dia sudah selesai jalan, ini akan berkaitan erat dengan actor.continue 
  // argument dari actor.Next dan argument dari handle_collatz ini harus sama
) -> actor.Next(#(Int, List(Int)), CollatzThread) {
  let #(previous_n, current_all_n) = state
  case collatz_thread {
    Calculate(n) -> {
      let previous_n = n
      echo previous_n
      // actor.continue memberi tanda bahwa benda ini itu SUDAH selesai memproses apapun yg sebelumnya diberikan, dan siap melanjutkan baca message berikutnya DENGAN state yang baru
      // artinya statenya bisa kita mulai yang baru untuk berikutnya
      actor.continue(collatz_calculation2(#(previous_n, current_all_n)))
    }

    GetResult(client) -> {
      // process.send ini digunakan untuk membalas kepada yang call actor agar memberikan apapun yang kita perlu dari Actor ini
      process.send(client, Ok(#(previous_n, current_all_n)))
      // Disini return 0 dan [] agar refresh statenya lagi, karena kalau tidak nanti array yang akan digunakan berikutnya akan ditumpuk oleh perhitungan baru
      actor.continue(#(0, []))
    }

    // Tidak biasanya suatu Actor kita kill seperti ini, tetapi ini bisa saja dilakukan jika entah kenapa perlu
    Shutdown -> actor.stop()
  }
}
