open Hal_storm_lib.Json_streaming_parser
open Printf


let rec cmp_c_struct (a : Cstruct.t) (b :Cstruct.t)  =
  match Cstruct.length a > 0 with
  |false -> true 
  | _->
    let c1  = Cstruct.get_char a 0  in
    let c2 = Cstruct.get_char b 0 in
    match c1 = c2 with
    |true  -> cmp_c_struct (Cstruct.sub a 1 (Cstruct.length a - 1)) (Cstruct.sub b 1 (Cstruct.length b - 1))
    |_ -> false 
   
    


let rec search_key_one_level (tape: tape_entry Dynarray.t ) (json : Cstruct.t) key index =
  match Dynarray.length tape <= index with
  | true -> - 1
  |_ -> 
  let o_entry = Dynarray.get  tape  index in
  match o_entry.tag  with
  |Atom Key ->
    let next_key = Cstruct.sub json o_entry.source_offset o_entry.length  in
    (match Cstruct.length next_key = Cstruct.length key with
     |true ->
       (match (cmp_c_struct next_key key) with
        |true -> index
        |_-> search_key_one_level tape json key (index + 1)
       )
       
    |_ -> search_key_one_level tape json key (index + 1)
    )

  |Atom Value ->
    search_key_one_level tape json key (index + 1)
  |OpenObject ->
    let link = o_entry.link in
    (match link with
     | Some idx -> search_key_one_level tape json key (idx  + 1)
     |None -> -1
    )
    
  |CloseObject-> -1
  |_-> -1 


let () =
  Printf.printf " Testing json path only \n";
  let json_1 = {|{"a": 5, "b": {"c": 10}, "d": 20}|} in
  let (status,state) = parse_tape (Cstruct.of_string json_1) {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start in
  assert (status = Wip);
  let k =  search_key_one_level state.tape (Cstruct.of_string json_1) (Cstruct.of_string {|"d"|}) 1 in
  Printf.printf "%d" k
