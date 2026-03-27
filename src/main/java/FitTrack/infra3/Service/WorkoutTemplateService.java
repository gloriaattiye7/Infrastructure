package FitTrack.infra3.Service;

import FitTrack.infra3.Repository.WorkoutTemplateRepository;
import FitTrack.infra3.domain.WorkoutTemplate;
import jakarta.transaction.Transactional;
import org.springframework.stereotype.Service;

import java.util.List;

@Service
@Transactional
public class WorkoutTemplateService {
    private final WorkoutTemplateRepository workoutTemplateRepository;

    public WorkoutTemplateService(WorkoutTemplateRepository workoutTemplateRepository) {
        this.workoutTemplateRepository = workoutTemplateRepository;
    }

    public void save(WorkoutTemplate workoutTemplate) {
        workoutTemplateRepository.save(workoutTemplate);
    }

    public List<WorkoutTemplate> getAllWorkoutTemplates() {
        return workoutTemplateRepository.findAll();
    }
}