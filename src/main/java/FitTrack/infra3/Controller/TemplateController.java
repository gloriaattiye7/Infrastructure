package FitTrack.infra3.Controller;

import FitTrack.infra3.Service.WorkoutTemplateService;
import FitTrack.infra3.domain.WorkoutTemplate;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;

import java.util.List;

@Controller
@RequestMapping("/template")
public class TemplateController {
    private final WorkoutTemplateService workoutTemplateService;

    public TemplateController(WorkoutTemplateService workoutTemplateService) {
        this.workoutTemplateService = workoutTemplateService;
    }

    @GetMapping("/add-template")
    public String showAddTemplatePage() {
        return "add-template";
    }

    @GetMapping("/all-template")
    public String showAllTemplatePage(Model model) {
        List<WorkoutTemplate> templates = workoutTemplateService.getAllWorkoutTemplates();
        model.addAttribute("workoutTemplates", templates);
        return "all-template";
    }

    @PostMapping("/add-template")
    public String addWorkoutTemplate(@RequestParam String name,
                                     @RequestParam String description,
                                     @RequestParam String exercises) {
        WorkoutTemplate workoutTemplate = new WorkoutTemplate();
        workoutTemplate.setName(name);
        workoutTemplate.setDescription(description);
        workoutTemplate.setExercises(exercises);
        workoutTemplateService.save(workoutTemplate);
        return "redirect:/template/all-template";
    }
}
