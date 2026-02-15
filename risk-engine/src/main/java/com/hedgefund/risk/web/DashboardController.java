package com.hedgefund.risk.web;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.GetMapping;

@Controller
public class DashboardController {

    @GetMapping({"/", "/ui", "/dashboard"})
    public String dashboard() {
        return "forward:/index.html";
    }
}
