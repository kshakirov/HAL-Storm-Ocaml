open Printf
open Hal_storm_lib.Markov_parser
open Hal_storm_lib.Json_streaming_parser

  

let () =

let (status, state) =    parse_tape (Cstruct.of_string json_empty)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in

assert(status =Wip);
assert(state.position = 2);
assert(List.length state.stack = 0);
assert(Dynarray.length state.tape = 2);
assert( Dynarray.get state.tape 0 = {tag=OpenObject; source_offset=0;length=2;link=Some 1});
assert( Dynarray.get state.tape 1 = {tag=CloseObject; source_offset=1;length=1;link=Some 0});
  
let (status, state) =    parse_tape (Cstruct.of_string json_obj)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in




assert(status =Wip);
assert(state.position = 7);
assert(List.length state.stack = 0);
assert(Dynarray.length state.tape = 4);
assert( Dynarray.get state.tape 0 = {tag=OpenObject; source_offset=0;length=7;link=Some 3});
assert( Dynarray.get state.tape 3 = {tag=CloseObject; source_offset=6;length=1;link=Some 0});
assert( Dynarray.get state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});

let (a_status, a_state) =    parse_tape (Cstruct.of_string json_empty_array)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in


assert(a_status =Wip);
assert(a_state.position = 2);
assert(Dynarray.length a_state.tape = 2);
assert( Dynarray.get a_state.tape 0 = {tag=OpenArray; source_offset=0;length=2;link=Some 1});
assert( Dynarray.get a_state.tape 1 = {tag=CloseArray; source_offset=1;length=1;link=Some 0});


let (a_status, a_state) =    parse_tape (Cstruct.of_string json_1_array)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in


assert(a_status =Wip);
assert(a_state.position = 3);
assert(Dynarray.length a_state.tape = 3);
assert( Dynarray.get a_state.tape 0 = {tag=OpenArray; source_offset=0;length=3;link=Some 2});
assert( Dynarray.get a_state.tape 2 = {tag=CloseArray; source_offset=2;length=1;link=Some 0});


let (b_status, b_state) =    parse_tape (Cstruct.of_string json_objec_array_empty)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
print_endline "Testging json objec  array";
print_int(b_state.position);

print_endline (show_parser_status  b_status);
print_int (Dynarray.length b_state.tape) ;
assert(b_status =Wip);
assert(b_state.position = 9);  
assert(Dynarray.length b_state.tape = 6);
print_endline (show_tape_entry  (Dynarray.get b_state.tape 5));
assert( Dynarray.get b_state.tape 0 = {tag=OpenArray; source_offset=0;length=9;link=Some 5});
assert( Dynarray.get b_state.tape 1= {tag=OpenObject; source_offset=1;length=7;link=Some 4});
assert( Dynarray.get b_state.tape 5= {tag=CloseArray; source_offset=8;length=1;link=Some 0});
assert( Dynarray.get b_state.tape 4= {tag=CloseObject; source_offset=7;length=1;link=Some 1});


let (multi_status, multi_state) =    parse_tape (Cstruct.of_string json_obj_multi)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json object with multiple simple keys   %s\n" json_obj_multi;
Printf.printf  "Last state position %d \n" multi_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status  multi_status);
Printf.printf "Tape length is %d \n" (Dynarray.length multi_state.tape) ;


assert(multi_status =Wip);
assert(multi_state.position = 13);
assert(List.length multi_state.stack = 0);
assert(Dynarray.length multi_state.tape = 6);
assert( Dynarray.get multi_state.tape 0 = {tag=OpenObject; source_offset=0;length=13;link=Some 5});
assert( Dynarray.get multi_state.tape 5 = {tag=CloseObject; source_offset=12;length=1;link=Some 0});
assert( Dynarray.get multi_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert( Dynarray.get multi_state.tape 3 = {tag=Atom Key; source_offset=7;length=3;link=None});


let (multi_status_array, multi_state_array) =    parse_tape (Cstruct.of_string json_array_multi)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json array with multiple simple values   %s\n" json_array_multi;
Printf.printf  "Last state position %d \n" multi_state_array.position;
Printf.printf "Last state is %s\n"  (show_parser_status  multi_status_array);
Printf.printf "Tape length is %d \n" (Dynarray.length multi_state_array.tape) ;


assert(multi_status_array =Wip);
assert(multi_state_array.position = 5);
assert(List.length multi_state_array.stack = 0);
assert(Dynarray.length multi_state_array.tape = 4);
assert( Dynarray.get multi_state_array.tape 0 = {tag=OpenArray; source_offset=0;length=5;link=Some 3});
assert( Dynarray.get multi_state_array.tape 3 = {tag=CloseArray; source_offset=4;length=1;link=Some 0});
assert( Dynarray.get multi_state_array.tape 1 = {tag=Atom Value; source_offset=1;length=1;link=None});
assert( Dynarray.get multi_state_array.tape 2 = {tag=Atom Value; source_offset=3;length=1;link=None});


let (multi_status_array_nested, multi_state_array_nested) =    parse_tape (Cstruct.of_string json_array_nested_array)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json array with multiple simple values   %s\n" json_array_nested_array;
Printf.printf  "Last state position %d \n" multi_state_array_nested.position;
Printf.printf "Last state is %s\n"  (show_parser_status  multi_status_array_nested);
Printf.printf "Tape length is %d \n" (Dynarray.length multi_state_array_nested.tape) ;


assert(multi_status_array_nested =Wip);
assert(multi_state_array_nested.position = 7);
assert(List.length multi_state_array_nested.stack = 0);
assert(Dynarray.length multi_state_array_nested.tape = 6);
assert( Dynarray.get multi_state_array_nested.tape 0 = {tag=OpenArray; source_offset=0;length=7;link=Some 5});
assert( Dynarray.get multi_state_array_nested.tape 1 = {tag=OpenArray; source_offset=1;length=5;link=Some 4});
assert( Dynarray.get multi_state_array_nested.tape 2 = {tag=Atom Value; source_offset=2;length=1;link=None});
assert( Dynarray.get multi_state_array_nested.tape 3 = {tag=Atom Value; source_offset=4;length=1;link=None});
assert( Dynarray.get multi_state_array_nested.tape 4 = {tag=CloseArray; source_offset=5;length=1;link=Some 1});
assert( Dynarray.get multi_state_array_nested.tape 5 = {tag=CloseArray; source_offset=6;length=1;link=Some 0});

let (object_array_status, object_array_state) =    parse_tape (Cstruct.of_string json_array)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json object with array value   %s\n" json_array;
Printf.printf  "Last state position %d \n" object_array_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status  object_array_status);
Printf.printf "Tape length is %d \n" (Dynarray.length object_array_state.tape) ;


assert(object_array_status =Wip);
assert(object_array_state.position = 11);
assert(List.length object_array_state.stack = 0);
assert(Dynarray.length object_array_state.tape = 7);
assert( Dynarray.get object_array_state.tape 0 = {tag=OpenObject; source_offset=0;length=11;link=Some 6});
assert( Dynarray.get object_array_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert( Dynarray.get object_array_state.tape 2 = {tag=OpenArray; source_offset=5;length=5;link=Some 5});
assert( Dynarray.get object_array_state.tape 3 = {tag=Atom Value; source_offset=6;length=1;link=None});
assert( Dynarray.get object_array_state.tape 4 = {tag=Atom Value; source_offset=8;length=1;link=None});
assert( Dynarray.get object_array_state.tape 5 = {tag=CloseArray; source_offset=9;length=1;link=Some 2});
assert( Dynarray.get object_array_state.tape 6 = {tag=CloseObject; source_offset=10;length=1;link=Some 0});

let json_object_nested = {|{"a":{"b":2}}|} in
let (object_nested_status, object_nested_state) =    parse_tape (Cstruct.of_string json_object_nested)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json object with object value   %s\n" json_object_nested;
Printf.printf  "Last state position %d \n" object_nested_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status  object_nested_status);
Printf.printf "Tape length is %d \n" (Dynarray.length object_nested_state.tape) ;


assert(object_nested_status =Wip);
assert(object_nested_state.position = 13);
assert(List.length object_nested_state.stack = 0);
assert(Dynarray.length object_nested_state.tape = 7);
assert( Dynarray.get object_nested_state.tape 0 = {tag=OpenObject; source_offset=0;length=13;link=Some 6});
assert( Dynarray.get object_nested_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert( Dynarray.get object_nested_state.tape 2 = {tag=OpenObject; source_offset=5;length=7;link=Some 5});
assert( Dynarray.get object_nested_state.tape 3 = {tag=Atom Key; source_offset=6;length=3;link=None});
assert( Dynarray.get object_nested_state.tape 4 = {tag=Atom Value; source_offset=10;length=1;link=None});
assert( Dynarray.get object_nested_state.tape 5 = {tag=CloseObject; source_offset=11;length=1;link=Some 2});
assert( Dynarray.get object_nested_state.tape 6 = {tag=CloseObject; source_offset=12;length=1;link=Some 0});

let json_object_after_array = {|{"a":[1],"b":2}|} in
let (object_after_array_status, object_after_array_state) =    parse_tape (Cstruct.of_string json_object_after_array)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json object after array value   %s\n" json_object_after_array;
Printf.printf  "Last state position %d \n" object_after_array_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status  object_after_array_status);
Printf.printf "Tape length is %d \n" (Dynarray.length object_after_array_state.tape) ;


assert(object_after_array_status =Wip);
assert(object_after_array_state.position = 15);
assert(List.length object_after_array_state.stack = 0);
assert(Dynarray.length object_after_array_state.tape = 8);
assert( Dynarray.get object_after_array_state.tape 0 = {tag=OpenObject; source_offset=0;length=15;link=Some 7});
assert( Dynarray.get object_after_array_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert( Dynarray.get object_after_array_state.tape 2 = {tag=OpenArray; source_offset=5;length=3;link=Some 4});
assert( Dynarray.get object_after_array_state.tape 3 = {tag=Atom Value; source_offset=6;length=1;link=None});
assert( Dynarray.get object_after_array_state.tape 4 = {tag=CloseArray; source_offset=7;length=1;link=Some 2});
assert( Dynarray.get object_after_array_state.tape 5 = {tag=Atom Key; source_offset=9;length=3;link=None});
assert( Dynarray.get object_after_array_state.tape 6 = {tag=Atom Value; source_offset=13;length=1;link=None});
assert( Dynarray.get object_after_array_state.tape 7 = {tag=CloseObject; source_offset=14;length=1;link=Some 0});


let json_array_after_array = {|  [[1],2]  |} in
let (array_after_array_status, array_after_array_state) =    parse_tape (Cstruct.of_string json_array_after_array)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json array after array value   %s\n" json_array_after_array;
Printf.printf  "Last state position %d \n" array_after_array_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status  array_after_array_status);
Printf.printf "Tape length is %d \n" (Dynarray.length array_after_array_state.tape) ;


assert(array_after_array_status =Wip);
assert(array_after_array_state.position = 11);
assert(List.length array_after_array_state.stack = 0);
assert(Dynarray.length array_after_array_state.tape = 6);
assert( Dynarray.get array_after_array_state.tape 0 = {tag=OpenArray; source_offset=2;length=7;link=Some 5});
assert( Dynarray.get array_after_array_state.tape 1 = {tag=OpenArray; source_offset=3;length=3;link=Some 3});
assert( Dynarray.get array_after_array_state.tape 2 = {tag=Atom Value; source_offset=4;length=1;link=None});
assert( Dynarray.get array_after_array_state.tape 3 = {tag=CloseArray; source_offset=5;length=1;link=Some 1});
assert( Dynarray.get array_after_array_state.tape 4 = {tag=Atom Value; source_offset=7;length=1;link=None});
assert( Dynarray.get array_after_array_state.tape 5 = {tag=CloseArray; source_offset=8;length=1;link=Some 0});

let json_whitespace = " \t{ \n\"a b\" \t: \r[ \t1, \n2, \r[ \t] \n] \t, \r\"b\" : 3} \n" in
let (whitespace_status, whitespace_state) =    parse_tape (Cstruct.of_string json_whitespace)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json with whitespace   %s\n" json_whitespace;
Printf.printf  "Last state position %d \n" whitespace_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status whitespace_status);
Printf.printf "Tape length is %d \n" (Dynarray.length whitespace_state.tape) ;


assert(whitespace_status =Wip);
assert(whitespace_state.position = 48);
assert(List.length whitespace_state.stack = 0);
assert(Dynarray.length whitespace_state.tape = 11);
assert( Dynarray.get whitespace_state.tape 0 = {tag=OpenObject; source_offset=2;length=44;link=Some 10});
assert( Dynarray.get whitespace_state.tape 1 = {tag=Atom Key; source_offset=5;length=5;link=None});
assert( Dynarray.get whitespace_state.tape 2 = {tag=OpenArray; source_offset=15;length=18;link=Some 7});
assert( Dynarray.get whitespace_state.tape 3 = {tag=Atom Value; source_offset=18;length=1;link=None});
assert( Dynarray.get whitespace_state.tape 4 = {tag=Atom Value; source_offset=22;length=1;link=None});
assert( Dynarray.get whitespace_state.tape 5 = {tag=OpenArray; source_offset=26;length=4;link=Some 6});
assert( Dynarray.get whitespace_state.tape 6 = {tag=CloseArray; source_offset=29;length=1;link=Some 5});
assert( Dynarray.get whitespace_state.tape 7 = {tag=CloseArray; source_offset=32;length=1;link=Some 2});
assert( Dynarray.get whitespace_state.tape 8 = {tag=Atom Key; source_offset=38;length=3;link=None});
assert( Dynarray.get whitespace_state.tape 9 = {tag=Atom Value; source_offset=44;length=1;link=None});
assert( Dynarray.get whitespace_state.tape 10 = {tag=CloseObject; source_offset=45;length=1;link=Some 0});

let json_object_string = {|{"a":"x,y}z\"\\"}|} in
let json_object_cstruct =Cstruct.of_string json_object_string in 
let (object_string_status, object_string_state) =    parse_tape json_object_cstruct  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json object with quoted separators   %s\n" json_object_string;
Printf.printf "\nTestging json object with quoted separators, Result is    %s\n" (Cstruct.to_string json_object_cstruct);
Printf.printf  "Last state position %d \n" object_string_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status object_string_status);
Printf.printf "Tape length is %d \n" (Dynarray.length object_string_state.tape) ;


assert(object_string_status =Wip);
assert(object_string_state.position = 17);
assert(List.length object_string_state.stack = 0);
assert(Dynarray.length object_string_state.tape = 4);
assert( Dynarray.get object_string_state.tape 0 = {tag=OpenObject; source_offset=0;length=17;link=Some 3});
assert( Dynarray.get object_string_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert( Dynarray.get object_string_state.tape 2 = {tag=Atom Value; source_offset=5;length=11;link=None});
assert( Dynarray.get object_string_state.tape 3 = {tag=CloseObject; source_offset=16;length=1;link=Some 0});

assert(Cstruct.to_string json_object_cstruct = json_object_string);

let json_array_strings = {|["a,\"b"  , "c]\\d"   ]|} in
let json_array_strings_cstruct = Cstruct.of_string json_array_strings in
let (array_strings_status, array_strings_state) =    parse_tape json_array_strings_cstruct  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json array with quoted separators and whitespace   %s\n" json_array_strings;
Printf.printf "Result is    %s\n" (Cstruct.to_string json_array_strings_cstruct);
Printf.printf  "Last state position %d \n" array_strings_state.position;
Printf.printf "Last state is %s\n"  (show_parser_status array_strings_status);
Printf.printf "Tape length is %d \n" (Dynarray.length array_strings_state.tape) ;


assert(array_strings_status =Wip);
assert(array_strings_state.position = 23);
assert(List.length array_strings_state.stack = 0);
assert(Dynarray.length array_strings_state.tape = 4);
assert( Dynarray.get array_strings_state.tape 0 = {tag=OpenArray; source_offset=0;length=23;link=Some 3});
assert( Dynarray.get array_strings_state.tape 1 = {tag=Atom Value; source_offset=1;length=7;link=None});
assert( Dynarray.get array_strings_state.tape 2 = {tag=Atom Value; source_offset=12;length=7;link=None});
assert( Dynarray.get array_strings_state.tape 3 = {tag=CloseArray; source_offset=22;length=1;link=Some 0});
assert(Cstruct.to_string json_array_strings_cstruct = json_array_strings);

let json_resume_string = {|{"a":"x\"y\\z"}|} in
let json_resume_buffer = Cstruct.create (String.length json_resume_string) in
let first_read_length = 11 in
Cstruct.blit_from_string json_resume_string 0 json_resume_buffer 0 first_read_length;
let (paused_status, paused_state) =    parse_tape (Cstruct.sub json_resume_buffer 0 first_read_length)  {
    position = 0;
    stack = [];
    tape = Dynarray.create ();
  }  Start
in
Printf.printf "\nTestging json string pause and resume   %s\n" json_resume_string;
Printf.printf "Paused position %d \n" paused_state.position;
Printf.printf "Paused status is %s\n" (show_parser_status paused_status);


assert(paused_status =NeedsMoreData);
assert(paused_state.position = 5);
assert(paused_state.stack = [ObjectFrame{open_index=0;state=ExpectingValue}]);
assert(Dynarray.length paused_state.tape = 2);
assert( Dynarray.get paused_state.tape 0 = {tag=OpenObject; source_offset=0;length=0;link=None});
assert( Dynarray.get paused_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert(Cstruct.to_string (Cstruct.sub json_resume_buffer 0 first_read_length) = "{\"a\":\"x\x01\x02y\\");

Cstruct.blit_from_string json_resume_string first_read_length json_resume_buffer first_read_length (String.length json_resume_string - first_read_length);
let (resumed_status, resumed_state) =    parse_tape
    (Cstruct.sub json_resume_buffer paused_state.position (String.length json_resume_string - paused_state.position))
    paused_state paused_status
in
Printf.printf "Resumed position %d \n" resumed_state.position;
Printf.printf "Resumed status is %s\n" (show_parser_status resumed_status);
Printf.printf "Tape length is %d \n" (Dynarray.length resumed_state.tape);
Printf.printf "Restored buffer is %s\n" (Cstruct.to_string json_resume_buffer);


assert(resumed_status =Wip);
assert(resumed_state.position = 15);
assert(List.length resumed_state.stack = 0);
assert(resumed_state.tape == paused_state.tape);
assert(Dynarray.length resumed_state.tape = 4);
assert( Dynarray.get resumed_state.tape 0 = {tag=OpenObject; source_offset=0;length=15;link=Some 3});
assert( Dynarray.get resumed_state.tape 1 = {tag=Atom Key; source_offset=1;length=3;link=None});
assert( Dynarray.get resumed_state.tape 2 = {tag=Atom Value; source_offset=5;length=9;link=None});
assert( Dynarray.get resumed_state.tape 3 = {tag=CloseObject; source_offset=14;length=1;link=Some 0});
assert(Cstruct.to_string json_resume_buffer = json_resume_string);
