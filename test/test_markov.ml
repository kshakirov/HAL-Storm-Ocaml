open Eio.Std
open Hal_storm_lib.Markov_parser
open List


let () =
  (* Обязательно заворачиваем вn Eio_main, чтобы работал Eio.Buf_read *)
  let rules = [(Cstruct.of_string {|\"|}, Cstruct.of_string "AA"); (Cstruct.of_string {|\\|}, Cstruct.of_string "BB"); (Cstruct.of_string {|"|}, Cstruct.of_string {|"|})] in
  let str_to_parse = {|value with \" quotes \" and \\ double slashes, here goes the real quote "|} in
  let str_to_parse_unfinished = {|value with \" quotes \" and \\ double slashes,|} in
  let str_reverse = {|value with AA quotes AA and BB double slashes, here goes the real quote "|} in
  let rules_reversed = [(Cstruct.of_string "AA" , Cstruct.of_string {|\"|}); (Cstruct.of_string "BB", Cstruct.of_string {|\\|} )] in 
  let buf_1 = (Cstruct.of_string str_to_parse ) in
  let (r, str, r_buf) = markov_parse buf_1 rules   0 in
  assert(r);
  assert(thd str = 72);
  Printf.printf "result  is %b %s %s %d\n" r (Cstruct.to_string  (fst3 str) ) (Cstruct.to_string (snd3 str)) (thd str);
  Printf.printf "%s \n" (Cstruct.to_string buf_1);


  let buf_2 = (Cstruct.of_string str_to_parse_unfinished) in
  let (r, str, r_buf) = markov_parse buf_2 rules   0 in
  Printf.printf "result is %b\n" r;
  Printf.printf " parse last position   is %s %s %d\n" (Cstruct.to_string  (fst3 str) ) (Cstruct.to_string (snd3 str)) (thd str);
  Printf.printf "%s \n" (Cstruct.to_string buf_2);
  assert(not r);

  let buf_3 = (Cstruct.of_string str_reverse ) in
  let (r, str, r_buf) = markov_parse buf_3  rules_reversed 0 in
  assert(not r);
  Printf.printf "result is %b\n" r;
  Printf.printf "%s \n" (Cstruct.to_string buf_3);
  
