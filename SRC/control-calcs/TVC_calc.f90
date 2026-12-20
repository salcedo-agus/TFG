subroutine TVC_moment_calculation(Rocket)
    use rocket_types
    use constants
    implicit none
    type(Rocket_t) Rocket
    real(8), parameter :: delta_max = 4.d0 ! [deg] Max. thrust deflection angle
    
    Rocket%TVC_moment = Rocket%stage(1)%T * sin(delta_max*pi/180.d0) * Rocket%first_stack_CM_qmax
end subroutine