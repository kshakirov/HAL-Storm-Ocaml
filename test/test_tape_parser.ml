open Printf
open Hal_storm_lib.Markov_parser


type atom_role = Key | Value [@@deriving show]

type tag =
  | OpenObject | CloseObject
  | OpenArray  | CloseArray
  | Atom of atom_role
  [@@deriving show]

type tape_entry = {
    tag : tag;
    source_offset : int;       (* Позиция начала элемента в исходном потоке. *)
    length : int;              (* Длина элемента в исходном потоке. *)
    mutable link : int option; (* Индекс парной записи в Tape, если она уже известна. *)
  } [@@deriving show]


type tape = tape_entry Dynarray.t



type object_state =
    | ReadingKeyOrClose
    | ReadingColon
    | ReadingValue
    | ReadingCommaOrClose
    | ReadingKey
    | ReadingQuote
    | ExpectingValue


type array_state =
    | ReadingValueOrClose
    | ReadingCommaOrClose
    | ReadingValue
    | ExpectingArrayValue


 type frame =
    | ObjectFrame of {
        open_index : int;      (* Индекс соответствующего OpenObject в Tape. *)
        state : object_state;  (* Текущая фаза разбора объекта. *)
      }
    | ArrayFrame of {
        open_index : int;      (* Индекс соответствующего OpenArray в Tape. *)
        state : array_state;   (* Текущая фаза разбора массива. *)
      }



type parse_contex = {
    position : int;    (* Текущая позиция в исходном потоке. *)
    stack : frame list; (* Стек ещё не закрытых объектов и массивов. *)
    tape : tape;        (* Общая изменяемая лента результата. *)

  }

type parser_status =
  |Success
  |Error
  |NeedsMoreData
  |Start
  |Wip
  [@@deriving show]

let json_obj = {|{"a":2}|}
let json_array = {|{"a":[1,2]}|}
let json_empty_array = {|[]|}
let json_1_array = {|[1]|}
let json_objec_array_empty = {|[{"a":2}]|}
let json_empty = {|{}|}
let json_obj_multi = {|{"a":2,"b":3}|}
let json_array_multi = {|[1,2]|}
let json_array_nested_array = {|[[1,2]]|}
let rules = [(Cstruct.of_string {|\"|}, Cstruct.of_string "\x01\x02"); (Cstruct.of_string {|\\|}, Cstruct.of_string "\x01\x01"); (Cstruct.of_string {|"|}, Cstruct.empty)] 
let rules_reversed = [(Cstruct.of_string "\x01\x02" , Cstruct.of_string {|\"|}); (Cstruct.of_string "\x01\x01", Cstruct.of_string {|\\|} )] 



let rec parse_array (seq: Cstruct.t) (p_state: parse_contex) =
  match Cstruct.length seq with
  | 0 -> (NeedsMoreData, p_state,seq)
  | _ ->
  let o = Cstruct.get_byte seq 0 in
  match o, p_state.stack with

  | (0x20 | 0x09 | 0x0A | 0x0D), ArrayFrame{state=(ReadingValueOrClose | ExpectingArrayValue | ReadingCommaOrClose);_}::rest ->
    parse_array (Cstruct.sub seq 1 (Cstruct.length seq - 1)) {position=p_state.position + 1;stack=p_state.stack;tape=p_state.tape}

  | 123, ArrayFrame{open_index;state=(ReadingValueOrClose | ExpectingArrayValue)}::rest ->
    Printf.printf  "A 123  %d %d \n"  o (Dynarray.length p_state.tape );
    (Wip,  {position=p_state.position; stack = ArrayFrame{open_index=open_index;state=ReadingValueOrClose }:: rest; tape =p_state.tape},seq)

  | 91, ArrayFrame{open_index;state=(ReadingValueOrClose | ExpectingArrayValue)}::rest ->
    Printf.printf  "A 91  %d %d \n"  o (Dynarray.length p_state.tape );
    (Wip,  {position=p_state.position; stack = ArrayFrame{open_index=open_index;state=ReadingValueOrClose }:: rest; tape =p_state.tape},seq)


  | 93, ArrayFrame{open_index;state=ReadingValueOrClose}::rest ->
    let open_array_elem = Dynarray.get  p_state.tape open_index in
    Dynarray.set  p_state.tape open_index {source_offset=open_array_elem.source_offset; length=p_state.position + 1 - open_array_elem.source_offset;link=Some (Dynarray.length p_state.tape);tag=open_array_elem.tag};
    Dynarray.add_last p_state.tape {source_offset=p_state.position;length=1;link= Some (open_index );tag=CloseArray};
    (Wip,  {position=p_state.position + 1; stack = rest; tape =p_state.tape},Cstruct.sub seq 1 (Cstruct.length seq - 1))

 | 34, ArrayFrame{open_index;state=ReadingValueOrClose | ExpectingArrayValue}::rest ->
    Printf.printf  "In Array 34  %d %d \n"  o (Dynarray.length p_state.tape ); 
    let (r, str, r_buf) = markov_parse (Cstruct.sub seq 1 (Cstruct.length seq -1  )) rules 0 in
    (
      match r with
      |true ->
        Dynarray.add_last  p_state.tape {source_offset=p_state.position;length=2 +   thd str;link=None;tag=Atom Value};
        Printf.printf  "ARRAY FRAME %d  %d \n"  p_state.position  (thd str) ;
        let (_, _, _) = markov_parse (Cstruct.sub seq 1 (1 + thd str)) rules_reversed 0 in 
        parse_array (Cstruct.sub seq (2 + thd str)  (Cstruct.length seq -2  - thd str )) {position=p_state.position + 2 +   (thd str);stack=ArrayFrame{open_index=open_index;state =ReadingCommaOrClose} :: rest;tape=p_state.tape}
      |_-> (NeedsMoreData,  p_state, seq)
    )

  | 44, ArrayFrame{open_index;state=(ReadingValue | ReadingValueOrClose )}::rest ->
    let new_frame = ArrayFrame{open_index; state = ExpectingArrayValue} in
    let last_elem = Dynarray.get_last p_state.tape in
    (match last_elem.tag with
     | Atom Value ->
       Dynarray.set p_state.tape (Dynarray.length p_state.tape - 1) {source_offset=last_elem.source_offset; length=p_state.position - last_elem.source_offset; link=None;tag=last_elem.tag}
     | _ -> ());
    parse_array (Cstruct.sub seq 1 (Cstruct.length seq - 1)) {position=p_state.position + 1;stack=(new_frame::rest); tape=p_state.tape}

  | 44, ArrayFrame{open_index;state=(ReadingCommaOrClose )}::rest ->
    let new_frame = ArrayFrame{open_index; state = ExpectingArrayValue} in
    parse_array (Cstruct.sub seq 1 (Cstruct.length seq - 1)) {position=p_state.position + 1;stack=(new_frame::rest); tape=p_state.tape}


  |_, ArrayFrame{open_index;state=(ReadingValueOrClose | ExpectingArrayValue)}::rest ->
    let new_frame = ArrayFrame{open_index;state=ReadingValue } in
    Dynarray.add_last p_state.tape {source_offset=p_state.position;length=0;link= None;tag=Atom Value};
    parse_array (Cstruct.sub seq 1 (Cstruct.length seq - 1)) {position=p_state.position + 1;stack=(new_frame::rest); tape=p_state.tape}


  | 93, ArrayFrame{open_index;state=ReadingValue|ReadingCommaOrClose as state}::rest ->
    let value_array_elem =Dynarray.get_last p_state.tape in
    let open_array_elem = Dynarray.get  p_state.tape open_index in
    let computed_length =
      
      match state with
        |ReadingCommaOrClose -> value_array_elem.length
        |  _-> p_state.position  - value_array_elem.source_offset
       in 
    Dynarray.set p_state.tape (Dynarray.length p_state.tape - 1) {source_offset=value_array_elem.source_offset;length=computed_length;link= None;tag=value_array_elem.tag};
    Dynarray.set  p_state.tape open_index {source_offset=open_array_elem.source_offset; length=p_state.position + 1 - open_array_elem.source_offset;link=Some (Dynarray.length p_state.tape);tag=open_array_elem.tag};
    Dynarray.add_last p_state.tape {source_offset=p_state.position;length=1;link= Some (open_index);tag=CloseArray};

    (Wip,  {position=p_state.position + 1; stack = rest; tape =p_state.tape},Cstruct.sub seq 1 (Cstruct.length seq - 1))

  |_, ArrayFrame{open_index;state=ReadingValue}::rest ->
    
    parse_array (Cstruct.sub seq 1 (Cstruct.length seq - 1)) {position=p_state.position + 1;stack=ArrayFrame{open_index; state=ReadingValue}::rest; tape=p_state.tape}

    
  |_-> (Error, p_state,seq)



let rec parse_object (seq: Cstruct.t) (p_state: parse_contex) =
  (* 34 = quote 44 =, 58=: 91= [, 125=} *)
  match Cstruct.length seq with
  | 0 -> (NeedsMoreData, p_state,seq)
  | _ ->
  let o = Cstruct.get_byte seq 0 in
  match o, p_state.stack with
  | 34, ObjectFrame{open_index;state=ReadingKeyOrClose}::rest ->
     let pos = p_state.position + 1 in
     let new_frame = ObjectFrame{open_index;state=ReadingKey } in
     Dynarray.add_last p_state.tape {source_offset=p_state.position;length=0;link=None;tag=Atom Key};

     parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=pos;stack=(new_frame :: rest);tape=p_state.tape}

  | 34, ObjectFrame{open_index;state=ReadingKey}::rest -> 
     let pos = p_state.position + 1 in
     let new_frame = ObjectFrame{open_index;state=ReadingColon } in
     let tape_elem = Dynarray.get_last  p_state.tape  in
     Dynarray.set p_state.tape (Dynarray.length  p_state.tape  - 1) {source_offset=tape_elem.source_offset; length=pos - tape_elem.source_offset;link= None;tag=tape_elem.tag};
     parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=pos;stack=(new_frame :: rest);tape=p_state.tape}

  | 34, ObjectFrame{open_index;state=ReadingQuote}::rest -> 
     let pos = p_state.position + 1 in
     let new_frame = ObjectFrame{open_index;state=ReadingKey } in
     Dynarray.add_last p_state.tape {source_offset=p_state.position;length=0;link=None;tag=Atom Key};
     parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=pos;stack=(new_frame :: rest);tape=p_state.tape}

  | _, ObjectFrame{open_index;state=ReadingKey}::rest -> 
     parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=p_state.position + 1;stack=(ObjectFrame{open_index;state=ReadingKey}::rest);tape=p_state.tape}

  | 58, ObjectFrame{open_index;state=ReadingColon}::rest ->

    let pos = p_state.position + 1 in
    let new_frame = ObjectFrame{open_index;state=ExpectingValue } in
    parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=pos;stack=(new_frame::rest);tape=p_state.tape}
  (* this below is not correct it requires quote to read *)

  | 123, ObjectFrame{open_index;state=ExpectingValue}::rest ->
    Printf.printf  "O 123  %d %d \n"  o (Dynarray.length p_state.tape );
    (Wip,  {position=p_state.position; stack = ObjectFrame{open_index=open_index;state=ReadingCommaOrClose }:: rest; tape =p_state.tape},seq)

  | 91, ObjectFrame{open_index;state=ExpectingValue}::rest ->
    Printf.printf  "O 91  %d %d \n"  o (Dynarray.length p_state.tape );
    (Wip,  {position=p_state.position; stack = ObjectFrame{open_index=open_index;state=ReadingCommaOrClose }:: rest; tape =p_state.tape},seq)

  | 34, ObjectFrame{open_index;state=ExpectingValue}::rest ->
    Printf.printf  "O 34  %d %d \n"  o (Dynarray.length p_state.tape ); 
    let (r, str, r_buf) = markov_parse (Cstruct.sub seq 1 (Cstruct.length seq -1  )) rules 0 in
    (
      match r with
      |true ->
        Dynarray.add_last  p_state.tape {source_offset=p_state.position;length=2 +   thd str;link=None;tag=Atom Value};
        Printf.printf  "MMMMMMMMM %d  %d \n"  p_state.position  (thd str) ;
        let (_, _, _) = markov_parse (Cstruct.sub seq 1 (1 + thd str)) rules_reversed 0 in 
        parse_object (Cstruct.sub seq (2 + thd str)  (Cstruct.length seq -2  - thd str )) {position=p_state.position + 2 +   (thd str);stack=ObjectFrame{open_index=open_index;state =ReadingCommaOrClose} :: rest;tape=p_state.tape}
      |_-> (NeedsMoreData,  p_state, seq)
    )

  
  | (0x20 | 0x09 | 0x0A | 0x0D) , ObjectFrame{open_index;state=(ExpectingValue | ReadingQuote | ReadingColon |ReadingKeyOrClose)}::rest ->
    parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=p_state.position + 1;stack=p_state.stack;tape=p_state.tape}

  | _, ObjectFrame{open_index;state=ExpectingValue}::rest ->
    let new_frame = ObjectFrame{open_index;state=ReadingCommaOrClose } in
    let pos = p_state.position in 
    Dynarray.add_last p_state.tape {source_offset=pos;length=0;link=None;tag=Atom Value};   
    parse_object  (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=pos + 1;stack=(new_frame::rest);tape=p_state.tape}

  | 44, ObjectFrame{open_index;state=ReadingCommaOrClose}::rest -> 
     let pos = p_state.position + 1 in
     let new_frame = ObjectFrame{open_index;state=ReadingQuote } in
     let last  = Dynarray.get_last  p_state.tape  in
     ( match last.tag with
       | Atom Value ->       Dynarray.set p_state.tape (Dynarray.length p_state.tape - 1) {source_offset=last.source_offset;length=p_state.position -  last.source_offset;link=None;tag=Atom Value};
       |_ -> ();
     );

     parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=pos;stack=(new_frame :: rest);tape=p_state.tape}



  (* |58,ObjectFrame{open_index;state=ReadingColon}::rest -> let pos = p_state.position + 1 in *)
  (*        pos *)
  (* | 91, ObjectFrame{open_index;state=ReadingValue}::rest -> 1 *)
  | 125, ObjectFrame{open_index;state=(ReadingKeyOrClose | ReadingCommaOrClose)}::rest ->


    let len = Dynarray.length p_state.tape in 
    let tape_elem_object = Dynarray.get  p_state.tape open_index  in
    (* Dynarray.set p_state.tape (len  - 1) {source_offset=tape_elem_object.source_offset; length=p_state.position  - tape_elem_object.source_offset;link= None;tag=tape_elem_object.tag}; *)
    let last  = Dynarray.get_last  p_state.tape  in
    ( match last.tag with
      | Atom Value ->       Dynarray.set p_state.tape (Dynarray.length p_state.tape - 1) {source_offset=last.source_offset;length=p_state.position -  last.source_offset;link=None;tag=Atom Value};
      |_ -> ();
    );

    Dynarray.set p_state.tape open_index {source_offset=tape_elem_object.source_offset; length=p_state.position + 1 - tape_elem_object.source_offset;link= Some(len);tag=tape_elem_object.tag};
    Dynarray.add_last p_state.tape {source_offset=p_state.position ;length=1;link=Some open_index;tag=CloseObject};


    (Wip, {position=p_state.position + 1; stack= rest; tape=p_state.tape}, (Cstruct.sub seq 1 (Cstruct.length seq - 1))) 


  | _, ObjectFrame{open_index;state=ReadingCommaOrClose}::rest -> 
    Printf.printf "value %d \n" o;
     parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  )) {position=p_state.position + 1;stack=(ObjectFrame{open_index;state=ReadingCommaOrClose}::rest);tape=p_state.tape}

  (* | 125, ObjectFrame{open_index;state=ReadingCommaOrClose}::rest -> 1 *)
  (* |b, ObjectFrame{open_index;state} ::rest -> 0 *)
  |_-> (Error,p_state, seq)


let rec parse_tape (seq: Cstruct.t) (state :parse_contex) (status :parser_status)=
  match Cstruct.length seq with
  |0 -> (status, state)
  |_->
  let b = Cstruct.get_byte seq 0 in 
  match b with
  | 0x20 | 0x09 | 0x0A | 0x0D ->
  
    parse_tape  (Cstruct.sub seq 1 (Cstruct.length seq -1  ))  {position=state.position + 1; stack=state.stack;tape= state.tape} status
  | 123 ->  let p = state.position + 1 in
            let frame = ObjectFrame{open_index=Dynarray.length state.tape;state=ReadingKeyOrClose} in
            let stack = frame ::state.stack in

            Dynarray.add_last state.tape {tag=OpenObject;source_offset=state.position;length=0;link=None};
            let (n_status, n_state,seq) = parse_object (Cstruct.sub seq 1 (Cstruct.length seq -1  ))  {position=p; stack=stack;tape=state.tape} in
            (match n_status with
             | Wip -> parse_tape  seq n_state n_status
             |NeedsMoreData -> (n_status,n_state)
             | _-> (Error, n_state)
            )

  | 91 -> let p = state.position + 1 in 
                let frame = ArrayFrame{open_index=Dynarray.length state.tape;state=ReadingValueOrClose} in
    let stack = frame ::state.stack in
    Printf.printf  "Array \n"  ;
    Dynarray.add_last state.tape {tag=OpenArray;source_offset=state.position;length=0;link=None};
            let (n_status, n_state,seq) = parse_array (Cstruct.sub seq 1 (Cstruct.length seq -1  ))  {position=p; stack=stack;tape=state.tape} in
            (match n_status with
             | Wip -> parse_tape  seq n_state n_status
             |NeedsMoreData -> (n_status,n_state)
             | _-> (Error, n_state)
            )
  | 93 ->  let (n_status, n_state,seq) = parse_array seq state in
    (match n_status with
     | Wip -> parse_tape  seq n_state n_status
     |NeedsMoreData -> (n_status,n_state)
     | _-> (Error, n_state)
      )
  | 125 ->  let (n_status, n_state,seq) = parse_object seq state in
    (match n_status with
     | Wip -> parse_tape  seq n_state n_status
     |NeedsMoreData -> (n_status,n_state)
     | _-> (Error, n_state)
    )

  | 44 | 34 ->
    (match state.stack with
     | ObjectFrame _ :: _ ->
       let (n_status, n_state, seq) = parse_object seq state in
       (match n_status with
        | Wip -> parse_tape seq n_state n_status
        |NeedsMoreData -> (n_status,n_state)
        | _ -> (Error, n_state))
     | ArrayFrame _ :: _ ->
       let (n_status, n_state, seq) = parse_array seq state in
       (match n_status with
        | Wip -> parse_tape seq n_state n_status
        |NeedsMoreData -> (n_status,n_state)
        | _ -> (Error, n_state))
     | _ -> (Error, state))

  |_  -> (Success, state)
            
    
  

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
