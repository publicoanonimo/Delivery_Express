import '../exceptions/app_exception.dart';

sealed class ViewState<T> {
  const ViewState();
}

class ViewStateInitial<T> extends ViewState<T> {
  const ViewStateInitial();
}

class ViewStateLoading<T> extends ViewState<T> {
  const ViewStateLoading();
}

class ViewStateSuccess<T> extends ViewState<T> {
  final T data;

  const ViewStateSuccess(this.data);
}

class ViewStateError<T> extends ViewState<T> {
  final String message;
  final ErrorType errorType;

  const ViewStateError(this.message, {this.errorType = ErrorType.unknown});
}

class ViewStateEmpty<T> extends ViewState<T> {
  const ViewStateEmpty();
}
