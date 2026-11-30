import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/bookmark.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/add_bookmark_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/remove_bookmark_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_bookmarks_usecase.dart';
import 'bookmark_state.dart';

class BookmarkCubit extends Cubit<BookmarkState> {
  final AddBookmarkUseCase addBookmarkUseCase;
  final RemoveBookmarkUseCase removeBookmarkUseCase;
  final GetBookmarksUseCase getBookmarksUseCase;

  List<Bookmark> _currentBookmarks = [];

  BookmarkCubit(this.addBookmarkUseCase, this.removeBookmarkUseCase, this.getBookmarksUseCase)
      : super(BookmarkInitial());

  List<Bookmark> get currentBookmarks => _currentBookmarks;

  Future<void> fetchBookmarks(String userId) async {
    emit(BookmarkLoading());
    try {
      _currentBookmarks = await getBookmarksUseCase(userId);
      emit(BookmarksLoaded(_currentBookmarks));
    } catch (e) {
      emit(BookmarkError(e.toString()));
    }
  }

  Future<void> addBookmark(String userId, int verseId) async {
    try {
      await addBookmarkUseCase(userId, verseId);
      _currentBookmarks = await getBookmarksUseCase(userId);
      emit(BookmarksLoaded(List<Bookmark>.from(_currentBookmarks)));
    } catch (e) {
      emit(BookmarkError(e.toString()));
    }
  }

  Future<void> removeBookmark(String userId, int verseId) async {
    try {
      await removeBookmarkUseCase(userId, verseId);
      _currentBookmarks = await getBookmarksUseCase(userId);
      emit(BookmarksLoaded(List<Bookmark>.from(_currentBookmarks)));
    } catch (e) {
      emit(BookmarkError(e.toString()));
    }
  }

  bool isBookmarked(int verseId) {
    return _currentBookmarks.any((b) => b.verseId == verseId);
  }
}
