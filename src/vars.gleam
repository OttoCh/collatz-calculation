import gleam/erlang/process.{type Subject}
import gleam/otp/actor

// Lets create a pipeline of data processing.
// I give a number
// Then it do that collatz conjectur
// when even do 3x + 1
// when odd divide by 2
// repeat until it == 1

pub fn main() -> Nil {
  // Let's try to use 5 threads to tackle any 0..n calculation and see if all return to 1, returning its calculation as an array
  // Sample Collatz calculation here
  // case argv.load().arguments {
  //   [n] -> {

  // Create 1 actor for each iteration
  // let initial_n =
  //   int.base_parse(n, 10)
  //   |> result.unwrap(1)

  // Create a new actor with an initial state, and it must call a function if someone gives it a command
  let assert Ok(actor) =
    #(0, [])
    |> actor.new()
    |> actor.on_message(handle_collatz)
    |> actor.start
  let subject = actor.data

  // Send a command so that the Actor we are targeting starts Calculate with argument 3
  process.send(subject, Calculate(3))
  // This is a Synchronized call, requesting the Actor we are targeting to provide a response within 10ms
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

pub fn collatz_calculation(state: #(Int, List(Int))) -> #(Int, List(Int)) {
  // io.println("n=" <> int.to_string(n))
  let #(n, current_all_n) = state
  let current_all_n = [n, ..current_all_n]
  case n {
    1 -> #(1, current_all_n)
    _ -> {
      case n % 2 {
        0 -> collatz_calculation(#(n / 2, current_all_n))
        _ -> collatz_calculation(#(3 * n + 1, current_all_n))
      }
    }
  }
}

pub type CollatzThread {
  // Types of commands that can be called by the Actor, do not put business logic here
  // Use this only to trigger the actor to run and to get the current result it holds
  // we can use generic type here with CollatzThread(element), but if there is no need, don't
  Calculate(Int)
  GetResult(result: Subject(Result(#(Int, List(Int)), Nil)))
  Shutdown
}

fn handle_collatz(
  // In this function, there should only be one state, meaning we need to make a tuple or a type if the data we use is complex
  // What we declare as arguments here will become a kind of global variable for that one actor
  state: #(Int, List(Int)),
  // These are the types of "commands" that can be called by the actor,
  collatz_thread: CollatzThread,
  // actor.Next only tells what should be done by this actor when it has finished running, this is closely related to actor.continue
  // the arguments of actor.Next and the arguments of handle_collatz must be the same
) -> actor.Next(#(Int, List(Int)), CollatzThread) {
  let #(previous_n, current_all_n) = state
  case collatz_thread {
    Calculate(n) -> {
      let previous_n = n
      echo previous_n
      // actor.continue indicates that this thing has FINISHED processing whatever was previously given, and is ready to continue reading the next message WITH the new state
      // meaning the state can be started anew for the next one
      actor.continue(collatz_calculation(#(previous_n, current_all_n)))
    }

    GetResult(client) -> {
      // process.send is used to reply to the caller so that the Actor provides whatever we need from this Actor
      process.send(client, Ok(#(previous_n, current_all_n)))
      // Here return 0 and [] to refresh the state again, because if not, the array used next will be stacked by the new calculation
      actor.continue(#(0, []))
    }

    // It's not common to kill an Actor like this, but it can be done if for some reason it's needed
    Shutdown -> actor.stop()
  }
}
