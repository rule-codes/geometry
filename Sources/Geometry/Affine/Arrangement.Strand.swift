#if Affine
    extension Arrangement {

        struct Strand {

            var low: Node
            var high: Node
            var turns: SIMD2<Int>
        }
    }

    extension Arrangement.Strand {

        var run: Arrangement.Node { high - low }
    }
#endif
