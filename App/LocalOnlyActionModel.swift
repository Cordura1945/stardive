import ActionModels
import StardiveProtocol

/// Never makes a network request. Complex instructions report that they require a model.
struct LocalOnlyActionModel: ActionModel {
    let name = "Local only"

    func actions(for request: ModelRequest) -> AsyncThrowingStream<ModelEvent, Error> {
        AsyncThrowingStream { stream in
            stream.finish(throwing: ActionModelError.badReply("Local mode supports opening known apps, Home, scrolling and Stop. Choose Venice or OpenRouter for other tasks."))
        }
    }
}
