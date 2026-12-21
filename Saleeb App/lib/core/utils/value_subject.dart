import 'dart:async';

/// A tiny "behavior subject": a broadcast stream that always replays its
/// latest value to new listeners.
class ValueSubject<T> {
  ValueSubject(T initialValue) : _value = initialValue;

  T _value;
  final _controller = StreamController<T>.broadcast(sync: true);

  T get value => _value;

  Stream<T> get stream => Stream<T>.multi((listener) {
    listener.add(_value);
    final subscription = _controller.stream.listen(
      listener.add,
      onError: listener.addError,
      onDone: listener.close,
    );
    listener.onCancel = subscription.cancel;
  });

  void add(T newValue) {
    _value = newValue;
    _controller.add(newValue);
  }

  Future<void> close() => _controller.close();
}
