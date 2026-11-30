import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app_mobile/features/quran/domain/entities/tafsir_source.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_tafsir_sources_usecase.dart';
import 'package:quran_app_mobile/features/quran/domain/usecases/get_verse_tafsir_usecase.dart';
import 'tafsir_state.dart';

class TafsirCubit extends Cubit<TafsirState> {
  final GetTafsirSourcesUseCase getTafsirSourcesUseCase;
  final GetVerseTafsirUseCase getVerseTafsirUseCase;

  TafsirSource? _selectedSource;
  List<TafsirSource> _tafsirSources = [];
  int? _currentSurahId;
  int? _currentVerseNumber;

  TafsirCubit(this.getTafsirSourcesUseCase, this.getVerseTafsirUseCase) : super(TafsirInitial());

  Future<void> fetchTafsirSources({
    int? autoLoadVerseId,
    int? surahId,
    int? verseNumber,
  }) async {
    _currentSurahId = surahId;
    _currentVerseNumber = verseNumber;
    emit(TafsirLoading(sources: _tafsirSources, selectedSource: _selectedSource));
    try {
      _tafsirSources = await getTafsirSourcesUseCase();
      if (_tafsirSources.isNotEmpty) {
        _selectedSource ??= _tafsirSources.first;
        if (autoLoadVerseId != null) {
          await getVerseTafsir(
            autoLoadVerseId,
            surahId: surahId,
            verseNumber: verseNumber,
          );
        } else {
          emit(TafsirSourcesLoaded(_tafsirSources, selectedSource: _selectedSource));
        }
      } else {
        emit(const TafsirError('لم يتم العثور على مصادر للتفسير.'));
      }
    } catch (e) {
      emit(TafsirError('خطأ في تحميل مصادر التفسير: $e'));
    }
  }

  Future<void> getVerseTafsir(
    int verseId, {
    int? surahId,
    int? verseNumber,
  }) async {
    if (surahId != null) _currentSurahId = surahId;
    if (verseNumber != null) _currentVerseNumber = verseNumber;

    if (_selectedSource == null) {
      emit(TafsirError('يرجى اختيار مصدر التفسير أولاً.', sources: _tafsirSources));
      return;
    }
    emit(TafsirLoading(sources: _tafsirSources, selectedSource: _selectedSource));
    try {
      final tafsirText = await getVerseTafsirUseCase(
        verseId,
        _selectedSource!.id,
        surahId: _currentSurahId,
        verseNumber: _currentVerseNumber,
      );
      emit(VerseTafsirLoaded(tafsirText, _selectedSource!, _tafsirSources));
    } catch (e) {
      emit(TafsirError('تعذر تحميل التفسير: $e', sources: _tafsirSources, selectedSource: _selectedSource));
    }
  }

  void selectTafsirSource(
    TafsirSource source, {
    int? verseId,
    int? surahId,
    int? verseNumber,
  }) {
    _selectedSource = source;
    if (surahId != null) _currentSurahId = surahId;
    if (verseNumber != null) _currentVerseNumber = verseNumber;

    if (verseId != null) {
      getVerseTafsir(
        verseId,
        surahId: _currentSurahId,
        verseNumber: _currentVerseNumber,
      );
    } else {
      emit(TafsirSourcesLoaded(_tafsirSources, selectedSource: _selectedSource));
    }
  }
}
