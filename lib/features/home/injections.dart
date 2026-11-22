import 'package:remindme_app/features/home/presentation/cubit/home_cubit.dart';
import 'package:get_it/get_it.dart';

void initHomeFeature(GetIt sl) {
  // Data source
  // sl.registerLazySingleton<HomeRemoteDatasource>(() => HomeRemoteDatasourceImpl(sl()));

  // Repository
  // sl.registerLazySingleton<HomeRepository>(
  //   () => HomeRepositoryImpl(remoteDataSource: sl(), networkInfo: sl()),
  // );

  // Use cases
  // sl.registerLazySingleton(() => GetHomeUseCase(sl()));

  // Cubit
  sl.registerFactory(() => HomeCubit());
}
