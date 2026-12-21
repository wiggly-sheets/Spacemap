import AppKit
import CoreText

extension GlyphStripView {
    /// Pen x that centres the run's **ink**, not its advance box. App-font
    /// glyphs carry asymmetric side bearings, so centring by advance leaves the
    /// visible glyph off-centre under its space number. Native icons fill their
    /// advance box exactly and keep the plain advance centring.
    static func inkCenteredX(for run: NSAttributedString, in line: CGRect) -> CGFloat {
        let ink = inkBounds(for: run)
        guard ink.width > 0 else { return line.midX - run.size().width / 2 }
        return line.midX - ink.midX
    }

    /// Real painted ink bounds of a run. CTLineGetBoundsWithOptions with
    /// .useGlyphPathBounds clamps minY to 0 for glyphs that sit entirely
    /// above the baseline (Search starts at 29/100 em), adding phantom ink
    /// below them. Glyph paths also carry stray specks far outside the icon
    /// (BBEdit reaches 130/100 em while its visible diamond is 99). Use the
    /// tight bounds of real contours, ignoring subpaths tiny against the
    /// font size.
    static func inkBounds(for run: NSAttributedString) -> CGRect {
        let line = CTLineCreateWithAttributedString(run)
        var union = CGRect.null
        for glyphRun in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            let count = CTRunGetGlyphCount(glyphRun)
            guard count > 0 else { continue }
            let attributes = CTRunGetAttributes(glyphRun) as NSDictionary
            guard let font = attributes[kCTFontAttributeName as String] as! CTFont? else { continue }
            let minExtent = CTFontGetSize(font) * 0.02
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(glyphRun, CFRange(location: 0, length: count), &glyphs)
            CTRunGetPositions(glyphRun, CFRange(location: 0, length: count), &positions)
            for index in 0..<count {
                guard let path = CTFontCreatePathForGlyph(font, glyphs[index], nil) else { continue }
                for subpath in glyphSubpaths(of: path) {
                    let box = subpath.boundingBoxOfPath
                    guard max(box.width, box.height) >= minExtent else { continue }
                    let moved = box.offsetBy(dx: positions[index].x, dy: positions[index].y)
                    union = union.isNull ? moved : union.union(moved)
                }
            }
        }
        return union.isNull ? .zero : union
    }

    private static func glyphSubpaths(of path: CGPath) -> [CGPath] {
        var result: [CGPath] = []
        var current: CGMutablePath?
        path.applyWithBlock { element in
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint:
                if let existing = current, let copied = existing.copy() { result.append(copied) }
                let next = CGMutablePath()
                next.move(to: points[0])
                current = next
            case .addLineToPoint:
                current?.addLine(to: points[0])
            case .addQuadCurveToPoint:
                current?.addQuadCurve(to: points[1], control: points[0])
            case .addCurveToPoint:
                current?.addCurve(to: points[2], control1: points[0], control2: points[1])
            case .closeSubpath:
                current?.closeSubpath()
            @unknown default:
                break
            }
        }
        if let existing = current, let copied = existing.copy() { result.append(copied) }
        return result
    }

    /// Anchor baseline for `line`, chosen so the union of the runs' ink
    /// is centred in `line`. Centring the union ink — not the line box —
    /// keeps the visible gaps above the tallest glyph and below the lowest
    /// glyph equal. Padding insets `line` symmetrically, so that equality
    /// holds at every padding value. Drawing every run on this one baseline
    /// still misaligns centres inside a segment: app-font ink extends below
    /// the baseline where digit ink ends at it, so digits sit high against
    /// their icons. The draw paths therefore centre each run's ink on the
    /// line mid via `baselinesAligningCentres(on:for:)`; this anchor stays
    /// only as the no-ink fallback baseline.
    static func sharedBaselineY(for runs: [NSAttributedString], in line: CGRect) -> CGFloat {
        var union: CGRect?
        for run in runs {
            let ink = inkBounds(for: run)
            guard ink.height > 0 else { continue }
            union = union?.union(ink) ?? ink
        }
        guard let union else {
            return line.midY - (runs.first.map { font(of: $0).capHeight / 2 } ?? 0)
        }
        return line.midY - (union.minY + union.maxY) / 2
    }

    /// Per-run baselines aligning every run's ink centre on a fixed centre
    /// line. Every run centred on the line mid keeps icons and numbers on the
    /// same centre, even though app glyphs differ in ink height (BBEdit is
    /// tall, Search short). Padding insets the line symmetrically, so top and
    /// bottom gaps stay equal at every padding value.
    static func baselinesAligningCentres(on centerY: CGFloat, for runs: [NSAttributedString]) -> [CGFloat] {
        runs.map { run in
            let ink = inkBounds(for: run)
            return ink.height > 0 ? centerY - ink.midY : centerY
        }
    }
}