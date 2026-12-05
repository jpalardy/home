module Search exposing (EmptyQuery(..), State, empty, new, results, suggestions, suggestionsWords, words)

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
        , emptyQuery : EmptyQuery
        }


new : List a -> (a -> Set String) -> EmptyQuery -> State a
new items keywordsFn emptyQuery =
    let
        addItem ( id, item ) index =
            Set.foldl
                (\kw -> Dict.update kw (Maybe.withDefault Set.empty >> Set.insert id >> Just))
                index
                (keywordsFn item)
    in
    State
        { items = Array.fromList items
        , index =
            items
                |> List.indexedMap Tuple.pair
                |> List.foldl addItem Dict.empty
        , emptyQuery = emptyQuery
        }


empty : State a
empty =
    new [] (always Set.empty) ShowNothing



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
suggestions count query ((State { index }) as state) =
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

                isSuggestion ( kw, postings ) =
                    String.startsWith barePrefix kw
                        && not (List.member kw subquery)
                        && overlapsMatching postings
            in
            index
                |> Dict.toList
                |> List.filter isSuggestion
                |> List.take count
                |> List.map (\( kw, _ ) -> String.join " " (subquery ++ [ sign ++ kw ]))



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
