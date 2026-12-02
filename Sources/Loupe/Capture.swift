import AppKit
import LoupeCore
@preconcurrency import ScreenCaptureKit
import Vision

struct CardReading: Sendable {
  let text: String
  /// Gold rarity stars counted on the card; 0 for the Enhance panel, which shows none.
  let stars: Int
  let confidence: Float
  var isEnhancement = false

  func resolveEnhancement(previous: Artifact, pieceName: String) throws -> Artifact {
    let artifact = try CardParser.parseEnhancement(text, previous: previous, pieceName: pieceName)
    // An exact match supplies context for noisy glyphs; changed stats still require confident OCR.
    guard confidence >= 0.65 || (confidence >= 0.5 && artifact.signature == previous.signature)
    else {
      throw ArtifactError("Waiting for a clearer reading of the changed artifact.")
    }
    return artifact
  }
}

/// A frame that couldn't be made ready for OCR. Unlike an `ArtifactError` it says nothing about
/// what the frame shows, and the next attempt may succeed, so it is never reused.
struct FramePreparationError: LocalizedError {
  let message: String
  var errorDescription: String? { message }
}

enum CardOCR {
  static func read(_ image: CGImage) throws -> CardReading {
    if let snapshot = try enhancementSnapshot(image), let heading = snapshot.heading {
      let result = try EnhancementLayout.assemble(snapshot.regions, heading: heading)
      return CardReading(
        text: result.text, stars: 0, confidence: result.confidence, isEnhancement: true)
    }
    return try readInventory(image)
  }

  static func enhancementSnapshot(_ image: CGImage, diagnostics: DiagnosticOCRTrace? = nil) throws
    -> (
      heading: TextRegion?, regions: [TextRegion]
    )?
  {
    let header = try recognize(
      image, in: CGRect(x: 0.06, y: 0.03, width: 0.70, height: 0.09), targetWidth: 1400,
      correctWords: true, kind: .enhanceHeading, diagnostics: diagnostics)
    let regions = try recognize(
      image, in: CGRect(x: 0.55, y: 0.08, width: 0.45, height: 0.44), targetWidth: 1200,
      kind: .enhanceStats, diagnostics: diagnostics)
    return enhancementSnapshot(header: header, regions: regions)
  }

  static func enhancementSnapshot(header: [TextRegion], regions: [TextRegion]) -> (
    heading: TextRegion?, regions: [TextRegion]
  )? {
    let heading = header.first(where: { $0.text.contains("/") && $0.text.contains(" of ") })
    let normalized = EnhancementLayout.normalized(regions)
    if heading != nil
      || (normalized.filter { $0.bounds.minX > 0.8 }.count >= 3
        && normalized.filter { $0.bounds.minX < 0.8 && !$0.text.hasPrefix("+") }.count >= 3)
    {
      return (heading, normalized)
    }
    return nil
  }

  /// `cardWidth`, in multiples of the window's height, is how far right of the slot line the card
  /// reaches: the Strongbox draws its card beside text of its own. Text past it is left out, and
  /// should Vision read a card line as one with text beside the card, running over its edge, the
  /// card is read again from the window cut off there, since leaving that line out could drop a
  /// substat.
  static func readInventory(
    _ image: CGImage, diagnostics: DiagnosticOCRTrace? = nil, cardWidth: Double? = nil
  ) throws
    -> CardReading
  {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.recognitionLanguages = ["en-US"]
    request.usesLanguageCorrection = false
    request.minimumTextHeight = 0.01
    try VNImageRequestHandler(cgImage: image).perform([request])
    let observations = request.results ?? []
    func text(_ observation: VNRecognizedTextObservation) -> String? {
      observation.topCandidates(1).first.map {
        CardParser.tidied($0.string.replacingOccurrences(of: "\n", with: " "))
      }
    }
    let slots = [
      "flower of life", "plume of death", "sands of eon", "goblet of eonothem", "circlet of logos",
    ]
    let anchors = observations.filter { obs in
      guard let text = text(obs)?.lowercased() else { return false }
      return slots.contains { text.contains($0) }
    }
    guard anchors.count == 1, let anchor = anchors.first else {
      throw ArtifactError(
        "Open one artifact card in Inventory or on a character's Artifacts screen. Comparison screens are not supported yet."
      )
    }
    let end =
      cardWidth.map {
        anchor.boundingBox.minX + $0 * Double(image.height) / Double(image.width)
      } ?? 1
    let left = max(0, anchor.boundingBox.minX - 0.025)
    // Down to the set line and its bonuses, which sit within 0.45 of the slot line.
    let overruns = observations.contains {
      $0.boundingBox.minX >= left && $0.boundingBox.minX < end && $0.boundingBox.maxX > end
        && $0.boundingBox.midY < anchor.boundingBox.minY
        && $0.boundingBox.midY > anchor.boundingBox.minY - 0.45
    }
    if overruns {
      let width = Int((end * Double(image.width)).rounded(.down))
      guard width > 0,
        let crop = image.cropping(to: CGRect(x: 0, y: 0, width: width, height: image.height))
      else { throw ArtifactError("Waiting for a clear card.") }
      return try readInventory(crop, diagnostics: diagnostics)
    }
    if text(anchor)?.contains("/") == true {
      throw ArtifactError("Waiting for a readable Enhance title and stat table.")
    }
    let right = min(1, left + 0.36)
    let card = observations.filter {
      $0.boundingBox.minX >= left && $0.boundingBox.midX < right && $0.boundingBox.minX < end
        && $0.boundingBox.minY <= anchor.boundingBox.maxY + 0.08
    }.sorted { $0.boundingBox.midY > $1.boundingBox.midY }
    if let diagnostics { recordInventoryCrop(image, card: card, trace: diagnostics) }
    var lines = CardRows.joined(
      card.compactMap { observation in
        text(observation).map {
          TextRegion(
            text: $0, bounds: observation.boundingBox,
            confidence: observation.topCandidates(1)[0].confidence)
        }
      })
    let isLevel = { (line: TextRegion) in
      line.text.range(of: #"^\+\s*\d{1,2}$"#, options: .regularExpression) != nil
    }
    // A level found by a second pass, whose confidence doesn't count against the card: Vision
    // is unsure of a lone tag, and the substats' rolls must fit the level anyway.
    var secondPass: CGRect?
    if !lines.contains(where: isLevel),
      let level = try recoveredLevel(image, lines: lines, left: left).first(where: isLevel)
    {
      lines = (lines + [level]).sorted { $0.bounds.midY > $1.bounds.midY }
      secondPass = level.bounds
    }
    // A one-digit tag, "+4", is often too small to find in the whole window, and enlarging it
    // loses it; the card's column on its own, at full size, has it.
    if !lines.contains(where: isLevel),
      let level = try recognize(
        image, in: CGRect(x: left, y: 0, width: right - left, height: 1),
        targetWidth: (right - left) * Double(image.width), kind: .inventoryCard, diagnostics: nil
      ).map({
        TextRegion(text: CardParser.tidied($0.text), bounds: $0.bounds, confidence: $0.confidence)
      }).first(where: isLevel)
    {
      lines = (lines + [level]).sorted { $0.bounds.midY > $1.bounds.midY }
      secondPass = level.bounds
    }
    // The main stat's value is the first number under the slot line. Vision can read the row of
    // stars below it as a number too, such as "1", so the last number above the level isn't it.
    guard
      let level = lines.first(where: isLevel)?.bounds,
      let mainValue = lines.first(where: {
        $0.bounds.minY > level.maxY && $0.bounds.midY < anchor.boundingBox.minY
          && $0.text.range(of: #"^\d[\d,.]*%?$"#, options: .regularExpression) != nil
      })?.bounds
    else { throw ArtifactError("Waiting for a clear level and main-stat value.") }
    let band = CGRect(
      x: left, y: level.maxY, width: right - left, height: max(0, mainValue.minY - level.maxY))
    let stars = countStars(in: image, band: band)
    let text = lines.map(\.text).joined(separator: "\n")
    // Judge only the lines the parser reads; Vision often reads the rarity stars as junk text.
    let judged =
      (CardParser.parsedLines(text).map { $0.map { lines[$0] } }
      ?? lines.filter { $0.bounds.minY >= level.minY - 0.23 }).filter { $0.bounds != secondPass }
    return CardReading(
      text: text, stars: stars, confidence: judged.map(\.confidence).min() ?? 0)
  }

  /// Vision sometimes skips the small white-on-dark level tag, so read the gap between the
  /// main-stat value and the first substat again, enlarged.
  private static func recoveredLevel(_ image: CGImage, lines: [TextRegion], left: Double) throws
    -> [TextRegion]
  {
    guard
      let substat = lines.firstIndex(where: {
        $0.text.range(of: #"[A-Za-z]\s*\+\s*\d"#, options: .regularExpression) != nil
      }),
      let value = lines[..<substat].last(where: {
        $0.text.range(of: #"^\d[\d,.]*%?$"#, options: .regularExpression) != nil
      }),
      value.bounds.minY > lines[substat].bounds.maxY
    else { return [] }
    let area = CGRect(
      x: left, y: 1 - value.bounds.minY, width: 0.12,
      height: value.bounds.minY - lines[substat].bounds.maxY)
    return try recognize(
      image, in: area, targetWidth: 900, kind: .inventoryCard, diagnostics: nil
    ).map {
      TextRegion(
        text: CardParser.tidied($0.text),
        bounds: $0.bounds, confidence: $0.confidence)
    }
  }

  private static func recognize(
    _ image: CGImage, in area: CGRect, targetWidth: Double, correctWords: Bool = false,
    kind: DiagnosticInputMetadata.Kind, diagnostics: DiagnosticOCRTrace?
  ) throws
    -> [TextRegion]
  {
    let rect = CGRect(
      x: Double(image.width) * area.minX, y: Double(image.height) * area.minY,
      width: Double(image.width) * area.width, height: Double(image.height) * area.height
    ).integral.intersection(CGRect(x: 0, y: 0, width: image.width, height: image.height))
    guard let crop = image.cropping(to: rect)
    else { throw FramePreparationError(message: "Waiting for the Enhance stat table.") }
    let scale = targetWidth / Double(crop.width)
    guard
      let canvas = CGContext(
        data: nil, width: Int(Double(crop.width) * scale), height: Int(Double(crop.height) * scale),
        bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { throw FramePreparationError(message: "Cannot prepare the Enhance stat table for OCR.") }
    canvas.interpolationQuality = .high
    canvas.draw(crop, in: CGRect(x: 0, y: 0, width: canvas.width, height: canvas.height))
    guard let tableImage = canvas.makeImage() else {
      throw FramePreparationError(message: "Cannot prepare the Enhance stat table for OCR.")
    }
    return try PreparedCardOCR.read(
      tableImage, crop: rect, captureSize: CGSize(width: image.width, height: image.height),
      kind: kind, correctWords: correctWords, trace: diagnostics)
  }

  private static func countStars(in image: CGImage, band: CGRect) -> Int {
    let rect = CGRect(
      x: band.minX * Double(image.width), y: (1 - band.maxY) * Double(image.height),
      width: band.width * Double(image.width), height: band.height * Double(image.height)
    ).integral
    guard rect.height > 0, let crop = image.cropping(to: rect) else { return 0 }
    let width = crop.width
    let height = crop.height
    var bytes = [UInt8](repeating: 0, count: width * height * 4)
    guard
      let context = CGContext(
        data: &bytes, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return 0 }
    context.draw(crop, in: CGRect(x: 0, y: 0, width: width, height: height))
    var runs: [Int] = []
    var run = 0
    for x in 0..<width {
      let gold = (0..<height).contains { y in
        let i = (y * width + x) * 4
        let r = Int(bytes[i])
        let g = Int(bytes[i + 1])
        let b = Int(bytes[i + 2])
        return r > 190 && g > 140 && b < 150 && g > b + 45
      }
      if gold {
        run += 1
      } else if run > 0 {
        runs.append(run)
        run = 0
      }
    }
    if run > 0 { runs.append(run) }
    return runs.filter { $0 >= max(3, image.width / 180) && $0 <= image.width / 25 }.count
  }
}

/// Set once, only on the capture queue.
private final class Flag: @unchecked Sendable {
  var isSet = false
}

private final class FrameReader: NSObject, SCStreamOutput, @unchecked Sendable {
  let receive:
    @Sendable (Result<CardReading, Error>, DiagnosticSampleKey?, DiagnosticCoverage, TimeInterval)
      -> Void
  let sessionID: UUID
  let gate = FrameGate()
  private let queue: DispatchQueue
  var pipeline: FramePipeline
  var recording: FrameRecording?
  /// Takes the next frame and when it arrived, or nil if capture ends first. A frame the stream
  /// reports idle repeats the last one, as it still showed when the idle frame arrived.
  var snapshot: ((CGImage?, TimeInterval) -> Void)?
  /// While an inventory scan reads its own frames, the live reader doesn't read any.
  var livePaused = false
  /// The held frame's deadline that a timer is set for.
  private var timer: TimeInterval?
  init(
    sessionID: UUID, diagnosticsEnabled: Bool, queue: DispatchQueue,
    receive:
      @escaping @Sendable (
        Result<CardReading, Error>, DiagnosticSampleKey?, DiagnosticCoverage, TimeInterval
      ) -> Void
  ) throws {
    self.sessionID = sessionID
    self.queue = queue
    self.receive = receive
    var ocr = try DiagnosticReader(sessionID: sessionID)
    ocr.setEnabled(diagnosticsEnabled)
    pipeline = FramePipeline(ocr: ocr)
  }
  func clear() {
    recording = nil
    snapshot?(nil, ProcessInfo.processInfo.systemUptime)
    snapshot = nil
    pipeline.clear()
  }
  func stream(
    _ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
    of type: SCStreamOutputType
  ) {
    guard gate.isActive, type == .screen, sampleBuffer.isValid,
      let attachments = CMSampleBufferGetSampleAttachmentsArray(
        sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
      let status = attachments.first?[.status] as? Int
    else { return }
    let time = ProcessInfo.processInfo.systemUptime
    let complete = status == SCFrameStatus.complete.rawValue
    if complete, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) {
      pipeline.show(buffer, at: time)
    } else if status != SCFrameStatus.idle.rawValue || !pipeline.hasFrame {
      pipeline.reset()
      return
    }
    guard gate.isActive else {
      clear()
      return
    }
    if let snapshot, let image = pipeline.image() {
      self.snapshot = nil
      snapshot(image, time)
    }
    if let recording, recording.wants(at: time), let image = pipeline.image() {
      do {
        if try recording.append(image, at: time) {
          self.recording = nil
          recording.ended(recording, recording.finish())
        }
      } catch {
        self.recording = nil
        recording.ended(recording, recording.finish(failure: error))
      }
    }
    guard gate.isActive else {
      clear()
      return
    }
    guard !livePaused else { return }
    deliver(complete ? pipeline.complete(at: time) : pipeline.idle(at: time))
  }

  private func deliver(_ delivery: FrameDelivery?) {
    if let delivery {
      guard gate.isActive else {
        clear()
        return
      }
      receive(delivery.result, delivery.key, delivery.coverage, delivery.frameTime)
    }
    // A held frame is read on time even if the stream goes quiet.
    guard let deadline = pipeline.deadline, deadline != timer else { return }
    timer = deadline
    let delay = max(0, deadline - ProcessInfo.processInfo.systemUptime)
    queue.asyncAfter(deadline: .now() + delay) { [weak self] in
      guard let self, gate.isActive, !livePaused else { return }
      timer = nil
      deliver(pipeline.tick(at: ProcessInfo.processInfo.systemUptime))
    }
  }
}

@MainActor
final class Capture: NSObject, SCContentSharingPickerObserver, SCStreamDelegate {
  private let runtime = CaptureRuntime()
  private var reader: FrameReader?
  private var selectedFilter: SCContentFilter?
  private(set) var selectedWindowID: CGWindowID?
  private var currentConnection: StreamConnection?
  private var streamConfiguration: SCStreamConfiguration?
  private var currentStream: SCStream? { currentConnection?.stream }
  /// Whether a game window is being captured.
  var isCapturing: Bool { currentConnection != nil }
  private var pickerRequested = false
  private var observingPicker = false
  private(set) var enabled = false
  private var diagnosticsEnabled = false
  private(set) var currentSample: DiagnosticSampleKey?
  /// When the frame behind the reading being delivered arrived, on the system uptime clock.
  private(set) var currentFrameTime: TimeInterval?
  /// The capture session readings come from. A new one starts with each stream.
  private(set) var sessionID: UUID?
  var diagnosticSessionStarted: ((UUID) -> Void)?
  var diagnosticCoverage: ((UUID, DiagnosticCoverage) -> Void)?
  private let queue = DispatchQueue(label: "Loupe.OCR", qos: .userInitiated)
  var receive: ((Result<CardReading, Error>) -> Void)?
  var status: ((String) -> Void)?
  var didStop: (() -> Void)?
  var recordingStatus: ((String, Bool) -> Void)?
  /// The folder of a recording that ended with at least one frame.
  var recordingSaved: ((URL) -> Void)?
  private var activeRecording: FrameRecording?
  var isRecording: Bool { activeRecording != nil }

  override init() {
    super.init()
    runtime.ready = { [weak self] in
      self?.status?("Live. Read the artifact in Inventory before opening Enhance.")
    }
    runtime.failed = { [weak self] error in
      guard let self else { return }
      stopRecording()
      reader = nil
      currentConnection = nil
      didStop?()
      if enabled {
        status?("Sharing is unavailable. Choose game window again. \(error.localizedDescription)")
      } else {
        status?(
          "Reader disabled, but macOS could not stop sharing. Stop sharing in macOS. \(error.localizedDescription)"
        )
      }
    }
  }

  func startRecording() {
    guard activeRecording == nil else { return }
    guard enabled, let reader, reader.gate.isActive else {
      recordingStatus?("Share the game window before recording.", false)
      return
    }
    let folder: URL
    do { folder = try FrameRecording.reserveFolder() } catch {
      recordingStatus?(error.localizedDescription, false)
      return
    }
    let recording = FrameRecording(folder: folder) { [weak self] recording, message in
      Task { @MainActor in self?.recordingEnded(recording, message: message) }
    }
    activeRecording = recording
    recordingStatus?("Recording the game window. Stop it when you're done.", true)
    queue.async {
      guard reader.gate.isActive else { return }
      reader.recording = recording
    }
  }

  /// A recording that filled up or failed. One stopped by hand reports through `stopRecording`,
  /// and a late report from it can't end a newer recording.
  private func recordingEnded(_ recording: FrameRecording, message: String) {
    if let saved = recording.saved { recordingSaved?(saved) }
    guard activeRecording === recording else { return }
    activeRecording = nil
    recordingStatus?(message, false)
  }

  func stopRecording() {
    guard let recording = activeRecording else { return }
    activeRecording = nil
    recordingStatus?("Saving the recording...", false)
    // The reader writes frames on the capture queue, so the count is final once it's run there.
    queue.async { [weak self, reader] in
      if reader?.recording === recording { reader?.recording = nil }
      let message = recording.finish()
      let saved = recording.saved
      Task { @MainActor in
        guard let self else { return }
        if let saved { self.recordingSaved?(saved) }
        // A recording started since then owns the status.
        guard self.activeRecording == nil else { return }
        self.recordingStatus?(message, false)
      }
    }
  }

  /// For an inventory scan or Strongbox run: `framesPerSecond`, read by the scan alone. Off
  /// restores five frames a second for the live reader. A frame is copied out only when the scan
  /// asks for one, about 3 ms for the whole window.
  func setScanning(_ on: Bool, framesPerSecond: Int32 = 20) {
    guard let reader, let stream = currentStream, let config = streamConfiguration else { return }
    queue.async { reader.livePaused = on }
    config.minimumFrameInterval = CMTime(value: 1, timescale: on ? framesPerSecond : 5)
    stream.updateConfiguration(config) { _ in }
  }

  /// Hands over the next frame of the shared window, or nil if capture ends or no frame comes
  /// within `timeout`, as when the stream goes quiet.
  func nextFrame(timeout: TimeInterval = 1) async -> CGImage? {
    await nextTimedFrame(timeout: timeout)?.image
  }

  /// The next frame, as `nextFrame`, and when it arrived on the system uptime clock: what it
  /// shows was on screen then, however late it's looked at.
  func nextTimedFrame(timeout: TimeInterval = 1) async -> (image: CGImage, time: TimeInterval)? {
    guard enabled, let reader, reader.gate.isActive else { return nil }
    let queue = queue
    return await withCheckedContinuation {
      (continuation: CheckedContinuation<(image: CGImage, time: TimeInterval)?, Never>) in
      queue.async {
        guard reader.gate.isActive else {
          continuation.resume(returning: nil)
          return
        }
        // The frame and the timeout both run on the capture queue; whichever is first answers.
        let answered = Flag()
        let earlier = reader.snapshot
        reader.snapshot = { image, time in
          earlier?(image, time)
          guard !answered.isSet else { return }
          answered.isSet = true
          continuation.resume(returning: image.map { ($0, time) })
        }
        queue.asyncAfter(deadline: .now() + timeout) {
          guard !answered.isSet else { return }
          answered.isSet = true
          continuation.resume(returning: nil)
        }
      }
    }
  }

  /// Saves the next frame of the shared window as a PNG.
  func saveSnapshot(_ done: @escaping @MainActor (Result<(url: URL, png: Data), Error>) -> Void) {
    guard enabled, let reader, reader.gate.isActive else {
      done(.failure(ArtifactError("Share the game window before taking a snapshot.")))
      return
    }
    let deliver: @Sendable (Result<(url: URL, png: Data), Error>) -> Void = { result in
      Task { @MainActor in done(result) }
    }
    queue.async {
      guard reader.gate.isActive else {
        deliver(.failure(ArtifactError("Capture stopped before the snapshot.")))
        return
      }
      // A second press before the frame arrives saves the same frame twice.
      let earlier = reader.snapshot
      reader.snapshot = { image, time in
        earlier?(image, time)
        guard let image else {
          deliver(.failure(ArtifactError("Capture stopped before the snapshot.")))
          return
        }
        deliver(Result { try CaptureFiles.saveSnapshot(image) })
      }
    }
  }

  func setDiagnosticsEnabled(_ value: Bool) {
    diagnosticsEnabled = value
    updateDiagnostics { $0.setEnabled(value) }
  }

  func finishDiagnosticReading(
    _ key: DiagnosticSampleKey, artifact: Artifact?, decision: String, state: DiagnosticState
  ) {
    updateDiagnostics { $0.finish(key, artifact: artifact, decision: decision, state: state) }
  }

  func recordDiagnosticState(_ state: DiagnosticState, key: DiagnosticSampleKey) {
    updateDiagnostics { $0.record(state, key: key) }
  }

  func expireDiagnostics() {
    guard diagnosticsEnabled else { return }
    updateDiagnostics { $0.expire(at: ProcessInfo.processInfo.systemUptime) }
  }

  private func updateDiagnostics(_ update: @escaping @Sendable (inout DiagnosticReader) -> Void) {
    guard let reader, enabled else { return }
    let token = runtime.generation
    queue.async { [weak self] in
      guard reader.gate.isActive else { return }
      update(&reader.pipeline.ocr)
      let coverage = reader.pipeline.ocr.coverage
      Task { @MainActor in
        guard let self, self.enabled, self.runtime.accepts(token) else { return }
        self.diagnosticCoverage?(reader.sessionID, coverage)
      }
    }
  }

  func freezeDiagnostics() async throws -> DiagnosticSnapshot {
    guard enabled, let reader, reader.gate.isActive else {
      throw DiagnosticError.invalid(
        "no active shared window; enable the reader and choose game window")
    }
    let token = runtime.generation
    diagnosticsEnabled = false
    let snapshot: DiagnosticSnapshot = try await withCheckedThrowingContinuation { continuation in
      queue.async {
        guard reader.gate.isActive else {
          continuation.resume(
            throwing: DiagnosticError.invalid("capture session ended during freeze"))
          return
        }
        continuation.resume(
          with: Result {
            try reader.pipeline.ocr.freeze(at: ProcessInfo.processInfo.systemUptime)
          })
      }
    }
    guard enabled, runtime.accepts(token), self.reader === reader else {
      throw DiagnosticError.invalid("capture session changed during freeze")
    }
    return snapshot
  }

  func chooseWindow() {
    guard enabled else {
      status?("Enable Loupe before choosing a game window.")
      return
    }
    let picker = SCContentSharingPicker.shared
    if !observingPicker {
      picker.add(self)
      observingPicker = true
    }
    pickerRequested = true
    var config = SCContentSharingPickerConfiguration()
    config.allowedPickerModes = [.singleWindow]
    config.excludedBundleIDs = [Bundle.main.bundleIdentifier ?? "io.github.xinding33.loupe"]
    picker.defaultConfiguration = config
    picker.isActive = true
    picker.present(using: .window)
    status?("Select the game window in the macOS picker.")
  }

  func setEnabled(_ value: Bool) {
    enabled = value
    pickerRequested = false
    replace(value ? selectedFilter : nil)
    if value {
      if selectedFilter == nil {
        status?("Choose game window to share it. Read Inventory again before Enhance.")
      }
    } else {
      SCContentSharingPicker.shared.isActive = false
      status?("Disabled. Capture, OCR, and recording are stopped.")
    }
  }

  func stop() async {
    setEnabled(false)
    await runtime.waitForTransition()
  }

  private func replace(_ filter: SCContentFilter?) {
    currentSample = nil
    currentFrameTime = nil
    sessionID = nil
    stopRecording()
    didStop?()
    reader = nil
    currentConnection = nil
    streamConfiguration = nil
    guard let filter else {
      runtime.replace(with: nil)
      return
    }
    SCContentSharingPicker.shared.isActive = true
    status?("Waiting for a fresh Inventory card. Sharing may need permission again.")
    runtime.replace { [weak self] token in
      guard let self else { throw ArtifactError("Capture closed.") }
      let config = SCStreamConfiguration()
      config.width = Int(filter.contentRect.width * Double(filter.pointPixelScale))
      config.height = Int(filter.contentRect.height * Double(filter.pointPixelScale))
      // Five frames a second; `ReadPacing` keeps OCR to two reads a second once settled.
      config.minimumFrameInterval = CMTime(value: 1, timescale: 5)
      // The pipeline keeps the latest frame's buffer until the next one, so one more than the
      // default three leaves the stream the surfaces it needs while a read runs.
      config.queueDepth = 4
      config.showsCursor = false
      config.capturesAudio = false
      let sessionID = UUID()
      let reader = try FrameReader(
        sessionID: sessionID, diagnosticsEnabled: self.diagnosticsEnabled, queue: self.queue
      ) {
        [weak self] result, sample, coverage, frameTime in
        Task { @MainActor in
          guard let self, self.enabled, self.runtime.accepts(token) else { return }
          self.currentSample = sample
          self.currentFrameTime = frameTime
          self.receive?(result)
          self.diagnosticCoverage?(sessionID, coverage)
        }
      }
      let stream = SCStream(filter: filter, configuration: config, delegate: self)
      try stream.addStreamOutput(
        reader, type: .screen, sampleHandlerQueue: self.queue)
      self.reader = reader
      self.streamConfiguration = config
      self.sessionID = sessionID
      self.diagnosticSessionStarted?(sessionID)
      let connection = StreamConnection(stream: stream, reader: reader, queue: self.queue)
      self.currentConnection = connection
      return connection
    }
  }

  nonisolated func contentSharingPicker(
    _ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?
  ) {
    let streamID = stream.map(ObjectIdentifier.init)
    Task { @MainActor in
      guard enabled,
        pickerRequested || (streamID != nil && streamID == currentStream.map(ObjectIdentifier.init))
      else { return }
      pickerRequested = false
      guard #available(macOS 15.2, *), let window = filter.includedWindows.first,
        filter.includedWindows.count == 1
      else {
        status?("Window tracking requires macOS 15.2 or later and a single shared window.")
        return
      }
      selectedWindowID = window.windowID
      selectedFilter = filter
      replace(filter)
    }
  }
  nonisolated func contentSharingPicker(
    _ picker: SCContentSharingPicker, didCancelFor stream: SCStream?
  ) {
    Task { @MainActor in
      guard enabled, pickerRequested else { return }
      pickerRequested = false
      status?("Window selection canceled. Choose game window to try again.")
    }
  }
  nonisolated func contentSharingPickerStartDidFailWithError(_ error: Error) {
    Task { @MainActor in
      guard enabled, pickerRequested else { return }
      pickerRequested = false
      status?("Window picker failed: \(error.localizedDescription)")
    }
  }
  nonisolated func stream(_ stream: SCStream, didStopWithError error: Error) {
    let streamID = ObjectIdentifier(stream)
    Task { @MainActor in
      guard enabled, streamID == currentStream.map(ObjectIdentifier.init) else { return }
      currentConnection?.captureEnded()
      replace(nil)
      status?("Capture ended. Choose game window again. \(error.localizedDescription)")
    }
  }
}

@MainActor
private final class StreamConnection: CaptureConnection {
  let stream: SCStream
  let reader: FrameReader
  let queue: DispatchQueue
  private enum State { case starting, running, ended }
  private var state = State.starting

  init(stream: SCStream, reader: FrameReader, queue: DispatchQueue) {
    self.stream = stream
    self.reader = reader
    self.queue = queue
  }

  func start() async throws {
    do {
      try await stream.startCapture()
      guard state != .ended else { throw ArtifactError("Capture ended while starting.") }
      state = .running
    } catch {
      state = .ended
      throw error
    }
  }
  func captureEnded() { state = .ended }
  func invalidate() {
    reader.gate.close()
    queue.async { [reader] in reader.clear() }
  }
  func stop() async throws {
    invalidate()
    if state == .running {
      try await stream.stopCapture()
      state = .ended
    }
    try? stream.removeStreamOutput(reader, type: .screen)
  }
}
