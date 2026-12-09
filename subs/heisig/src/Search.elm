module Search exposing (EmptyQuery(..), State, empty, filterSuggestions, new, results, suggestions, suggestionsWords, words)

import Array exposing (Array)
import Dict exposing (Dict)
import Set exposing (Set)



-------------------------------------------------
-- helpers, if needed


words : String -> List String
words str =
    str
        |> String.toLower
        |> String.words
        |> List.filter (\word -> word /= "" && word /= "-")


suggestionsWords : String -> List String
suggestionsWords str =
    if String.endsWith " " str then
        words str ++ [ "" ]

    else
        words str



-------------------------------------------------


type EmptyQuery
    = ShowNothing
    | ShowAll


type State a
    = State
        { items : Array a
        , index : Dict String (Set Int)
        , suggestible : List String
        , emptyQuery : EmptyQuery
        }


new : List a -> (a -> Set String) -> EmptyQuery -> State a
new items keywordsFn emptyQuery =
    let
        addItem ( id, item ) idx =
            Set.foldl
                (\kw -> Dict.update kw (Maybe.withDefault Set.empty >> Set.insert id >> Just))
                idx
                (keywordsFn item)

        index =
            items
                |> List.indexedMap Tuple.pair
                |> List.foldl addItem Dict.empty
    in
    State
        { items = Array.fromList items
        , index = index
        , suggestible = Dict.keys index
        , emptyQuery = emptyQuery
        }


empty : State a
empty =
    new [] (always Set.empty) ShowNothing


filterSuggestions : (String -> Bool) -> State a -> State a
filterSuggestions filterFn (State state) =
    State { state | suggestible = List.filter filterFn state.suggestible }



-------------------------------------------------


results : List String -> State a -> List a
results query ((State { items, emptyQuery }) as state) =
    case ( matchingIds query state, emptyQuery ) of
        ( Nothing, ShowNothing ) ->
            []

        ( Nothing, ShowAll ) ->
            Array.toList items

        ( Just ids, _ ) ->
            ids
                |> Set.toList
                |> List.filterMap (\id -> Array.get id items)


suggestions : Int -> List String -> State a -> List String
suggestions count query ((State { index, suggestible }) as state) =
    let
        -- inlined to avoid List.Extra dependency
        unconsLast list =
            case List.reverse list of
                [] ->
                    Nothing

                last_ :: rest ->
                    ( last_, List.reverse rest )
                        |> Just
    in
    case unconsLast query of
        Nothing ->
            []

        Just ( "", [] ) ->
            []

        Just ( prefix, subquery ) ->
            let
                overlapsMatching =
                    case matchingIds subquery state of
                        Nothing ->
                            always True

                        Just ids ->
                            \postings -> (not << Set.isEmpty) (Set.intersect postings ids)

                ( barePrefix, sign ) =
                    if String.startsWith "-" prefix then
                        ( String.dropLeft 1 prefix, "-" )

                    else
                        ( prefix, "" )

                isSuggestion kw =
                    String.startsWith barePrefix kw
                        && not (List.member kw subquery)
                        && overlapsMatching (Dict.get kw index |> Maybe.withDefault Set.empty)

                collect n kws =
                    case kws of
                        [] ->
                            []

                        kw :: rest ->
                            if n <= 0 then
                                []

                            else if isSuggestion kw then
                                kw :: collect (n - 1) rest

                            else
                                collect n rest
            in
            suggestible
                |> collect count
                |> List.map (\kw -> String.join " " (subquery ++ [ sign ++ kw ]))



-------------------------------------------------


matchingIds : List String -> State a -> Maybe (Set Int)
matchingIds query (State { index }) =
    let
        postings kw =
            Dict.get kw index |> Maybe.withDefault Set.empty

        ( negativeWords, positiveWords ) =
            query
                |> List.partition (String.startsWith "-")
    in
    case List.map postings positiveWords of
        [] ->
            Nothing

        first :: rest ->
            rest
                |> List.foldl Set.intersect first
                |> (\hits ->
                        negativeWords
                            |> List.map (String.dropLeft 1 >> postings)
                            |> List.foldl (\a b -> Set.diff b a) hits
                   )
                |> Just
