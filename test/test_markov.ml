open Eio.Std
open Hal_storm_lib.Markov_parser
open List


let () =
  (* Обязательно заворачиваем вn Eio_main, чтобы работал Eio.Buf_read *)
  let rules = [(Cstruct.of_string {|\"|}, Cstruct.of_string "\x01\x02"); (Cstruct.of_string {|\\|}, Cstruct.of_string "\x01\x01"); (Cstruct.of_string {|"|}, Cstruct.empty)] in
  let str_to_parse = {|value with \" quotes \" and \\ double slashes, here goes the real quote "|} in
  let str_to_parse_unfinished = {|value with \" quotes \" and \\ double slashes,|} in
  let str_reverse = "value with \x01\x02 quotes \x01\x02 and \x01\x01 double slashes, here goes the real quote \"" in
  let rules_reversed = [(Cstruct.of_string "\x01\x02" , Cstruct.of_string {|\"|}); (Cstruct.of_string "\x01\x01", Cstruct.of_string {|\\|} )] in 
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
  assert(Cstruct.to_string buf_3 = str_to_parse);
  Printf.printf "result is %b\n" r;
  Printf.printf "%s \n" (Cstruct.to_string buf_3);
  


  let str_with_letters = {|AA BB \" \\ AA BB "|} in
  let buf_with_letters = Cstruct.of_string str_with_letters in
  let (letters_found, letters_rule, _) = markov_parse buf_with_letters rules 0 in
  assert(letters_found);
  assert(thd letters_rule = String.length str_with_letters - 1);
  assert(Cstruct.to_string buf_with_letters = "AA BB \x01\x02 \x01\x01 AA BB \"");
  let (reverse_found, _, _) = markov_parse buf_with_letters rules_reversed 0 in
  assert(not reverse_found);
  assert(Cstruct.to_string buf_with_letters = str_with_letters);
