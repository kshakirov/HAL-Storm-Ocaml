open Printf
open Markov_parser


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
            
    
